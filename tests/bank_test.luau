-- Leonida Account + Cash + BuckMe payment, affordability, rollback, and refund tests.
-- swap_test.py puts real_garages_game in front of this as GAME_MOD.
local BANK_PASSED, BANK_FAILED = 0, 0
do
	local function check(ok: boolean, what: string)
		if ok then BANK_PASSED += 1 else BANK_FAILED += 1; print("FAILED: bank: " .. what) end
	end
	local wallet, bm, la_on, la_bal, debit_fail, credit_cap = 1500, 10000, false, 50000, false, nil :: number?
	local la_log: { any } = {}
	local exports: { [string]: any } = {}
	local function set_la(enabled: boolean)
		la_on = enabled
		if enabled then
			exports["leonida_account.balance"] = function() return { ok = true, balance = la_bal } end
			exports["leonida_account.take"] = function(amount: number, note: string?, from: string?)
				table.insert(la_log, { op = "take", amount = amount, note = note, from = from })
				if la_bal < amount then return { ok = false, error = "余额不足" } end
				la_bal -= amount
				return { ok = true, amount = amount, balance = la_bal }
			end
			exports["leonida_account.add"] = function(amount: number, note: string?, from: string?)
				table.insert(la_log, { op = "add", amount = amount, note = note, from = from })
				la_bal += amount
				return { ok = true, amount = amount, balance = la_bal }
			end
		else
			exports["leonida_account.balance"] = nil
			exports["leonida_account.take"] = nil
			exports["leonida_account.add"] = nil
		end
	end
	local vise: any = {
		log = function() end,
		joaat = function() return 1 end,
		native = {
			resolve = function(name: string)
				if name == "VISE::_ADD_CASH" or name == "VISE::_BANK_DEBIT" or name == "VISE::_BANK_CREDIT" then return 1 end
				return nil
			end,
			call = function(name: string, _sig: string, a: any, b: any)
				if name == "VISE::_ADD_CASH" then
					if a == 0x545AA73A then bm += b; return bm end
					if a == 0x96F2DE61 then wallet += b; return wallet end
				elseif name == "VISE::_BANK_DEBIT" then
					if debit_fail then return -1 end
					if a > bm then return 0 end
					bm -= a
					return a
				elseif name == "VISE::_BANK_CREDIT" then
					if bm == 0 and credit_cap == -1 then return -1 end
					local took = if credit_cap ~= nil then math.min(a, credit_cap) else a
					bm += took
					return took
				end
				return 0
			end,
		},
		exports = {
			has = function(name: string) return exports[name] ~= nil end,
			call = function(name: string, ...) return exports[name](...) end,
		},
	}
	local Core = { CASH_BELOW = 1000, in_cash = function(amount: number, w: number) return amount > 0 and amount < 1000 and w >= amount end }
	local G = GAME_MOD(vise, function(name: string)
		if name == "real_garages_core" then return Core end
		if name == "real_garages_slots" then return {} end
		if name == "real_garages_refit" then return { new = function() return { tick = function() end, busy = function() return false end } end } end
		return {}
	end)

	-- 1. Without Leonida Account installed
	set_la(false)
	check(G.cash() == 1500 and G.buckme_balance() == 10000 and G.leonida_balance() == nil and G.bank() == 10000, "without Leonida Account: cash & BuckMe independent, account nil")
	local ok, why, cash_paid, how = G.pay(400, "小额测试")
	check(ok and why == nil and cash_paid == 400 and how == "现金" and wallet == 1100 and bm == 10000, "small bill paid in cash")
	ok, why, cash_paid, how = G.pay(2000, "大额测试")
	check(ok and why == nil and cash_paid == 0 and how == "BuckMe" and wallet == 1100 and bm == 8000, "bill >= $1000 paid from BuckMe")
	local can, no = G.can_pay(20000)
	check(not can and no == "BuckMe 余额不足。", "without Leonida Account: BuckMe insufficient message: " .. tostring(no))
	wallet, bm = 100, 200
	can, no = G.can_pay(500)
	check(not can and no == "余额不足（现金 $100，BuckMe $200）。", "without Leonida Account: small bill shows Cash + BuckMe: " .. tostring(no))

	-- 2. With Leonida Account installed
	wallet, bm, la_bal = 1500, 10000, 50000
	set_la(true)
	check(G.cash() == 1500 and G.buckme_balance() == 10000 and G.leonida_balance() == 50000 and G.bank() == 59999, "with Leonida Account: independent balances and $1 BuckMe reserve")
	can, no = G.can_pay(59999)
	check(can and no == nil, "can_pay allows exact combined BuckMe($9,999)+Bank($50,000)")
	can, no = G.can_pay(60000)
	check(not can and no == "余额不足（BuckMe $10,000，银行账户 $50,000）。", "with Leonida Account: itemized BuckMe + Bank insufficient: " .. tostring(no))
	wallet, bm, la_bal = 100, 200, 50
	can, no = G.can_pay(500)
	check(not can and no == "余额不足（现金 $100，BuckMe $200，银行账户 $50）。", "with Leonida Account: small bill shows Cash + BuckMe + Bank: " .. tostring(no))

	-- 3. Split payment: BuckMe ($1 reserve) + Leonida Account
	wallet, bm, la_bal, la_log = 1500, 10000, 50000, {}
	ok, why, cash_paid, how = G.pay(25000, "拉菲车行：涡轮增压")
	check(ok and why == nil and cash_paid == 0 and bm == 1 and la_bal == 34999 and how == "BuckMe $9,999 + 银行账户 $15,001", "split payment keeps $1 in BuckMe and reports split source: " .. tostring(how))
	check(#la_log == 1 and la_log[1].op == "take" and la_log[1].amount == 15001 and la_log[1].note == "拉菲车行：涡轮增压", "note forwarded to Leonida Account")

	-- 4. Pure Leonida Account payment when BuckMe == 0
	bm, la_log = 0, {}
	ok, why, cash_paid, how = G.pay(5000, "阳光车库：购置场地")
	check(ok and cash_paid == 0 and bm == 0 and la_bal == 29999 and how == "银行账户", "pure Leonida Account payment when BuckMe is $0: " .. tostring(how))

	-- 5. Atomic rollback when BuckMe debit fails after Leonida Account take
	bm, la_bal, debit_fail, la_log = 5000, 20000, true, {}
	ok, why, cash_paid, how = G.pay(10000, "回滚测试")
	check(not ok and bm == 5000 and la_bal == 20000 and #la_log == 2 and la_log[1].op == "take" and la_log[2].op == "add" and la_log[2].amount == 5001, "atomic rollback restores Leonida Account if BuckMe debit fails")
	debit_fail = false

	-- 6. Refund overflow to Leonida Account + BuckMe==0 fallback
	bm, la_bal, credit_cap, la_log = 95000, 20000, 5000, {}
	G.refund(12000, 0, "拉菲车行：恢复出厂退款")
	check(bm == 100000 and la_bal == 27000 and #la_log == 1 and la_log[1].op == "add" and la_log[1].amount == 7000, "refund overflow settles into Leonida Account")
	bm, la_bal, credit_cap, la_log = 0, 27000, -1, {}
	G.refund(3000, 0, "阳光车库退款")
	check(bm == 0 and la_bal == 30000 and #la_log == 1 and la_log[1].op == "add" and la_log[1].amount == 3000, "BuckMe==0 refund fallback settles into Leonida Account")
end
