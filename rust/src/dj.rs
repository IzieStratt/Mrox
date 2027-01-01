//! djungelskog (https://github.com/espcaa/djungelskog) support. Its ids are a separate, small sequence, so they are
//! tracked as `dj<n>` to keep them apart from Owl's confession numbers. It logs `anon post #<n> accepted` or
//! `anon post #<n> rejected`, and posts accepted ones as `*<n>*: text` (`*#<n>*: TW: ...` with a warning).
use regex_lite::Regex;
use std::sync::LazyLock;

/// `dj 79`, `dj79` or `dj #79` as the stored id `dj79`.
pub fn parse_id(input: &str) -> Option<String> {
    static ID: LazyLock<Regex> = LazyLock::new(|| Regex::new(r"^(?i:dj)\s*#?\s*([0-9]+)$").unwrap());
    ID.captures(input.trim()).map(|c| format!("dj{}", &c[1]))
}

/// A whole decision line from the log channel: the stored id, and true when accepted.
pub fn parse_status(text: &str) -> Option<(String, bool)> {
    static LINE: LazyLock<Regex> = LazyLock::new(|| Regex::new(r"^anon post #([0-9]+) (accepted|rejected)$").unwrap());
    LINE.captures(text.trim()).map(|c| (format!("dj{}", &c[1]), &c[2] == "accepted"))
}

/// Whether a message in the post channel is the accepted post for `number`.
pub fn is_post(text: &str, number: &str) -> bool {
    text.starts_with(&format!("*{number}*:")) || text.starts_with(&format!("*#{number}*:"))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ids_need_the_prefix() {
        assert_eq!(parse_id("dj 79").as_deref(), Some("dj79"));
        assert_eq!(parse_id("DJ#79").as_deref(), Some("dj79"));
        assert_eq!(parse_id("79"), None);
        assert_eq!(parse_id("dj"), None);
    }

    #[test]
    fn only_whole_decision_lines_count() {
        assert_eq!(parse_status("anon post #77 accepted"), Some(("dj77".into(), true)));
        assert_eq!(parse_status("anon post #78 rejected"), Some(("dj78".into(), false)));
        assert_eq!(parse_status("is anon post #78 rejected"), None);
    }

    #[test]
    fn post_prefixes() {
        assert!(is_post("*77*: hi", "77"));
        assert!(is_post("*#77*: TW: hi", "77"));
        assert!(!is_post("*770*: hi", "77"));
    }
}
