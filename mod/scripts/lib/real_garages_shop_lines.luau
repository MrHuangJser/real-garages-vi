-- Real Garages VI: what Rafi says as you pull in, by place and time of day. No game calls.
-- He works at Euroform Automotive and does this on the side: his supervisor mustn't know (never Marv, it isn't his place). By day he's at
-- work in town, so at Wild Hog Point in those hours he took the day off (user, 2026-12-27).

local Lines = {}

local WORK_FROM, WORK_TO = 8, 18 -- his hours at Euroform
local AGAIN_S = 180 -- the same place says nothing new for this long

Lines.SAYS = {
	town_day = {
		"快开进来，主管吃午饭去了。",
		"动作快点，别等主管回来了。",
		"有人问起，就说你是来换机油的。",
		"又是你？正好，比干本职工作强多了。",
		"小点声，我这会儿名义上在盘点呢。",
	},
	town_night = {
		"算你走运，我还没下班。",
		"下班时间，不记账也不留单。",
		"主管回家了，这店归咱们了。",
		"我跟他们说在加班，倒也不算撒谎。",
	},
	hog_day = {
		"今天请假了，别跟我主管说。",
		"要是欧风打来电话，就说我病了。",
		"这周请得最值的一天病假。",
		"没主管也没打卡机，这儿真自在。",
	},
	hog_night = {
		"早该打声招呼，我可就住这儿。",
		"脚下留神，半边灯都坏了。",
		"正准备睡呢，开过来让我瞧瞧。",
		"这儿没邻居，动静多大都随你。",
	},
	-- now and then instead, at Wild Hog Point, by what you bring
	boat = { "把船拴好，我去拿工具。", "留神点，别撞坏我的浮台。" },
	plane = { "麻烦关一下引擎，我还想保住帽子。", "接这活前我没修过机翼，别介意。" },
	heli = { "等旋翼停稳再说，我是认真的。", "我的午饭被你吹进海里了。" },
	land = { "这儿没有欧风抽成，一律打八折。", "自家工坊价，比城里便宜两成。" }, -- (Data.workshop.spots, rate)
} :: { [string]: { string } }

local last: { [string]: number } = {} -- which line each list said last
local when: { [string]: number } = {} -- when each place last said one

-- What he says now, or nil when he said something here a moment ago. hog: at Wild Hog Point; kind: boat, plane, heli, land or nil; now: seconds,
-- any clock that only goes up; roll(n): 1 to n.
function Lines.greet(hog: boolean, hour: number, kind: string?, now: number, roll: (n: number) -> number): string?
	local place = if hog then "hog" else "town"
	if when[place] and now - when[place] < AGAIN_S then return nil end
	when[place] = now
	local list = place .. (if hour >= WORK_FROM and hour < WORK_TO then "_day" else "_night")
	if hog and kind and Lines.SAYS[kind] and roll(3) == 1 then list = kind :: string end
	local says = Lines.SAYS[list]
	local i = roll(#says)
	if i == last[list] then i = i % #says + 1 end
	last[list] = i
	return "拉菲：" .. says[i]
end

return Lines
