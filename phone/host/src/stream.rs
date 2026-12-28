//! The page as a stream: the browser itself sends a JPEG each time the page has changed (the DevTools protocol's
//! screencast), so nothing is asked for on a timer and a still page sends nothing.

use serde_json::Value;
use webview2_com::Microsoft::Web::WebView2::Win32::*;
use webview2_com::{
    CallDevToolsProtocolMethodCompletedHandler, CoTaskMemPWSTR, DevToolsProtocolEventReceivedEventHandler,
};
use windows::core::PWSTR;

fn send(webview: &ICoreWebView2, method: &str, params: &str) -> windows::core::Result<()> {
    let name = method.to_string();
    let method = CoTaskMemPWSTR::from(method);
    let params = CoTaskMemPWSTR::from(params);
    let done = CallDevToolsProtocolMethodCompletedHandler::create(Box::new(move |result, _| {
        if let Err(e) = result {
            crate::log(format!("{name}: {e}"));
        }
        Ok(())
    }));
    unsafe { webview.CallDevToolsProtocolMethod(*method.as_ref().as_pcwstr(), *params.as_ref().as_pcwstr(), &done) }
}

/// Hears the stream's pictures. Once for a view, before the first `start`.
pub fn listen(webview: &ICoreWebView2, mut picture: impl FnMut(Vec<u8>) + 'static) -> windows::core::Result<()> {
    let event = CoTaskMemPWSTR::from("Page.screencastFrame");
    let wv = webview.clone();
    unsafe {
        let receiver = webview.GetDevToolsProtocolEventReceiver(*event.as_ref().as_pcwstr())?;
        let mut token = 0i64;
        receiver.add_DevToolsProtocolEventReceived(
            &DevToolsProtocolEventReceivedEventHandler::create(Box::new(move |_, args| {
                let Some(args) = args else { return Ok(()) };
                let mut json = PWSTR::null();
                args.ParameterObjectAsJson(&mut json)?;
                let json = CoTaskMemPWSTR::from(json).to_string();
                let Ok(v) = serde_json::from_str::<Value>(&json) else { return Ok(()) };
                // Answered before anything else: with two unanswered the browser drops pictures, the last one too.
                if let Some(id) = v["sessionId"].as_i64() {
                    let _ = send(&wv, "Page.screencastFrameAck", &format!("{{\"sessionId\":{id}}}"));
                }
                if let Some(bytes) = v["data"].as_str().and_then(base64) {
                    picture(bytes);
                }
                Ok(())
            })),
            &mut token,
        )?;
        std::mem::forget(receiver); // (kept as long as the host runs: with it gone nothing might be heard)
    }
    Ok(())
}

pub fn start(webview: &ICoreWebView2) -> windows::core::Result<()> {
    send(webview, "Page.enable", "{}")?;
    let params = format!(
        "{{\"format\":\"jpeg\",\"quality\":90,\"maxWidth\":{},\"maxHeight\":{},\"everyNthFrame\":1}}",
        crate::W,
        crate::H
    );
    send(webview, "Page.startScreencast", &params)
}

pub fn stop(webview: &ICoreWebView2) {
    let _ = send(webview, "Page.stopScreencast", "{}");
}

pub fn base64(s: &str) -> Option<Vec<u8>> {
    let mut out = Vec::with_capacity(s.len() / 4 * 3);
    let (mut all, mut bits) = (0u32, 0u32);
    for c in s.bytes() {
        let v = match c {
            b'A'..=b'Z' => c - b'A',
            b'a'..=b'z' => c - b'a' + 26,
            b'0'..=b'9' => c - b'0' + 52,
            b'+' => 62,
            b'/' => 63,
            b'=' => break,
            _ => return None,
        };
        all = all << 6 | u32::from(v);
        bits += 6;
        if bits >= 8 {
            bits -= 8;
            out.push((all >> bits) as u8);
        }
    }
    Some(out)
}

fn two(d: &[u8], at: usize) -> u32 {
    u32::from(d[at]) << 8 | u32::from(d[at + 1])
}

/// Where a JPEG's frame header is.
fn header(d: &[u8]) -> Option<usize> {
    let mut i = 2;
    while i + 9 < d.len() && d[i] == 0xFF {
        if (0xC0..=0xC2).contains(&d[i + 1]) {
            return Some(i);
        }
        i += 2 + two(d, i + 2) as usize;
    }
    None
}

/// Width and height of a JPEG, from its frame header.
pub fn size(d: &[u8]) -> Option<(u32, u32)> {
    header(d).map(|i| (two(d, i + 7), two(d, i + 5)))
}

/// Makes a JPEG a few columns and rows larger without touching its picture, and says its size now. A JPEG is stored in whole
/// blocks (16 pixels here), so what is missing to the next full block is in the file already, hidden by the size in the
/// header. `nth` picks one of the sizes there are, and all of them have their turn before one comes again.
///
/// Why: some layers the game runs on know a texture by its address and size. The game gives a new picture the memory of one
/// released before, and at the same size they went on showing that one, for a moment or for good (GitHub issue 14). The widths
/// alone were too few: 15, and it was back after about a hundred pictures.
pub fn enlarge(d: &mut [u8], nth: u64) -> Option<(u32, u32)> {
    let i = header(d)?;
    let (w, h) = (two(d, i + 7), two(d, i + 5));
    let parts = usize::from(d[i + 9]);
    if w == 0 || h == 0 || parts == 0 || i + 10 + 3 * parts > d.len() {
        return Some((w, h));
    }
    // (One part alone is stored in blocks of 8, whatever it says.)
    let block = |shift: u8| {
        let most = (0..parts).map(|k| u32::from(d[i + 11 + 3 * k] >> shift & 15)).max().unwrap_or(1).max(1);
        if parts == 1 { 8 } else { 8 * most }
    };
    let choices = |n: u32, block: u32| u64::from(n.next_multiple_of(block) - n + 1);
    let (across, down) = (choices(w, block(4)), choices(h, block(0)));
    let (wide, high) = (w + (nth % across) as u32, h + (nth / across % down) as u32);
    d[i + 5..i + 7].copy_from_slice(&(high as u16).to_be_bytes());
    d[i + 7..i + 9].copy_from_slice(&(wide as u16).to_be_bytes());
    Some((wide, high))
}

#[cfg(test)]
mod tests {
    #[test]
    fn base64_as_the_browser_sends_it() {
        assert_eq!(super::base64("/9j/4A=="), Some(vec![0xFF, 0xD8, 0xFF, 0xE0]));
        assert_eq!(super::base64("SGVsbG8="), Some(b"Hello".to_vec()));
        assert_eq!(super::base64("a b"), None);
    }
    #[test]
    fn size_of_a_picture() {
        let d = [0xFF, 0xD8, 0xFF, 0xE0, 0, 4, 1, 1, 0xFF, 0xC0, 0, 17, 8, 0x04, 0xB6, 0x02, 0xB2, 3, 0, 0];
        assert_eq!(super::size(&d), Some((690, 1206)));
    }
    #[test]
    fn larger_up_to_the_block_and_no_further() {
        // 690 x 1206, three parts, colour at half the size: blocks of 16
        let d = [0xFF, 0xD8, 0xFF, 0xC0, 0, 17, 8, 0x04, 0xB6, 0x02, 0xB2, 3, 1, 0x22, 0, 2, 0x11, 1, 3, 0x11, 1, 0xFF, 0xDA];
        let sizes: Vec<(u32, u32)> = (0..166)
            .map(|n| {
                let mut e = d;
                let now = super::enlarge(&mut e, n).unwrap();
                assert_eq!(super::size(&e), Some(now));
                now
            })
            .collect();
        assert!(sizes.iter().all(|&(w, h)| (690..=704).contains(&w) && (1206..=1216).contains(&h)));
        assert_eq!(sizes[..165].iter().collect::<std::collections::HashSet<_>>().len(), 165, "each has its turn");
        assert_eq!((sizes[0], sizes[165]), ((690, 1206), (690, 1206)));
        let mut wide = d; // colour at half the width only: blocks of 16 x 8
        wide[13] = 0x21;
        assert_eq!(super::enlarge(&mut wide.clone(), 15 * 2), Some((690, 1208)));
        assert_eq!(super::enlarge(&mut wide, 15 * 3), Some((690, 1206)));
        assert_eq!(super::enlarge(&mut [0xFF, 0xD8], 1), None);
    }
}
