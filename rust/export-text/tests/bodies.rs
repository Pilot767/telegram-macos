#![forbid(unsafe_code)]

use telegram_export_text::{BodyFormat, message_bodies};

fn decode(hex: &str) -> Vec<u8> {
    if hex == "-" {
        return Vec::new();
    }
    (0..hex.len()).step_by(2).map(|i| u8::from_str_radix(&hex[i..i + 2], 16).unwrap()).collect()
}

#[test]
fn recorded_messages() {
    for (i, line) in include_str!("bodies.txt").lines().enumerate() {
        let mut fields = line.split_whitespace();
        let data = decode(fields.next().unwrap());
        let html = decode(fields.next().unwrap());
        let json = fields.next().unwrap();
        let result = message_bodies(&data, BodyFormat::Both).unwrap();
        if json == "!" {
            assert!(result.messages[0].is_none());
            assert!(result.bytes.is_empty());
            assert_eq!(message_bodies(&data, BodyFormat::Html).unwrap().bytes, html, "HTML line {}", i + 1);
        } else {
            let item = result.messages[0].as_ref().unwrap();
            assert_eq!(&result.bytes[item.html.clone()], html, "HTML line {}", i + 1);
            assert_eq!(&result.bytes[item.json.clone()], decode(json), "JSON line {}", i + 1);
        }
    }
}

#[test]
fn the_line_after_a_quote_or_a_block_of_code_starts_without_an_empty_one() {
    let html = |text: &str, marks: &[(i32, i32, u8)]| {
        let mut row = record(text.as_bytes());
        for &(from, to, kind) in marks {
            row.extend(from.to_le_bytes());
            row.extend(to.to_le_bytes());
            row.push(kind);
            if kind == 7 {
                row.extend(record(b""));
            }
        }
        String::from_utf8(message_bodies(&record(&row), BodyFormat::Html).unwrap().bytes).unwrap()
    };
    let (quote, pre) = (5, 7);
    assert_eq!(html("a\nq\nb", &[(2, 3, quote)]), "a<br><blockquote>q</blockquote>b");
    assert_eq!(html("q\n\nb", &[(0, 1, quote)]), "<blockquote>q</blockquote><br>b");
    assert_eq!(html("q\nr", &[(0, 1, quote), (2, 3, quote)]), "<blockquote>q</blockquote><blockquote>r</blockquote>");
    assert_eq!(
        html("q\nr", &[(0, 1, quote), (1, 3, quote)]),
        "<blockquote>q</blockquote><blockquote><br>r</blockquote>"
    );
    assert_eq!(html("q b\nc", &[(0, 1, quote)]), "<blockquote>q</blockquote> b<br>c");
    assert_eq!(html("c\r\nb", &[(0, 1, pre)]), "<pre><code>c</code></pre>b");
    assert_eq!(html("c\nd\nb", &[(0, 3, pre), (4, 5, 0)]), "<pre><code>c\nd</code></pre><strong>b</strong>");
}

fn record(data: &[u8]) -> Vec<u8> {
    let mut bytes = (data.len() as u32).to_le_bytes().to_vec();
    bytes.extend_from_slice(data);
    bytes
}

#[test]
fn refusal_does_not_remove_other_messages() {
    let first = record(&record(b"a&b"));
    let last = record(&record(b"tag"));
    let mut damaged = record(b"ABC");
    damaged.extend([0; 8]);
    damaged.push(255);
    let input = [first, record(&damaged), record(&record(&[255])), last].concat();
    let result = message_bodies(&input, BodyFormat::Both).unwrap();
    assert_eq!(result.messages.len(), 4);
    assert_eq!(result.messages[0].as_ref().unwrap().html, 0..7);
    assert!(result.messages[1].is_none());
    assert!(result.messages[2].is_none());
    assert_eq!(result.messages[3].as_ref().unwrap().html, 7..10);
    assert_eq!(result.bytes, b"a&amp;btag");
    assert!(message_bodies(&input[..input.len() - 1], BodyFormat::Both).is_none());
}

#[test]
fn page_and_record_limits() {
    let frame = record(&record(b"&"));
    let mut page = frame.repeat(5000);
    assert_eq!(message_bodies(&page, BodyFormat::Html).unwrap().bytes, b"&amp;".repeat(5000));
    page.extend(frame);
    assert!(message_bodies(&page, BodyFormat::Html).is_none());
    let mut row = record(b"hi");
    row.extend([0; 9].repeat(4097));
    assert!(message_bodies(&record(&row), BodyFormat::Json).unwrap().messages[0].is_none());
    let huge = record(&record(&vec![0; 1 << 20]));
    assert!(message_bodies(&huge, BodyFormat::Html).unwrap().messages[0].is_none());
}

#[test]
fn rejects_a_repeated_long_link_without_leaking_partial_output() {
    let mut row = record(&[b'a'; 64]);
    row.extend(0_i32.to_le_bytes());
    row.extend(64_i32.to_le_bytes());
    row.push(8);
    row.extend(record(&vec![b'a'; 80_000]));
    for i in 1_i32..64 {
        row.extend(i.to_le_bytes());
        row.extend(64_i32.to_le_bytes());
        row.push(0);
    }
    let input = [record(&row), record(&record(b"next"))].concat();
    let result = message_bodies(&input, BodyFormat::Both).unwrap();
    assert!(result.messages[0].is_none());
    assert_eq!(result.messages[1].as_ref().unwrap().html, 0..4);
    assert_eq!(result.bytes, b"next");
}
