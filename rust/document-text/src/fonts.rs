const FIXED_WIDTH: [&[u8]; 12] = [
    b"andale mono",
    b"cascadia",
    b"consolas",
    b"courier",
    b"dejavu sans mono",
    b"jetbrains mono",
    b"liberation mono",
    b"lucida console",
    b"menlo",
    b"monaco",
    b"sf mono",
    b"sfmono",
];

pub(crate) fn is_fixed_width(lowercase_family: &[u8]) -> bool {
    FIXED_WIDTH.iter().any(|start| lowercase_family.starts_with(start))
}
