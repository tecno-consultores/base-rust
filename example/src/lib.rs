/// Applies a bounded percentage discount to an integer amount.
pub fn apply_discount(amount: u32, percent: u32) -> Result<u32, &'static str> {
    if percent > 100 {
        return Err("percent must be in 0..=100");
    }
    let reduction = amount
        .checked_mul(percent)
        .ok_or("multiplication overflow")?
        / 100;
    Ok(amount - reduction)
}

/// Formats an integer amount using the pinned `itoa` crate to exercise offline crates.io caching.
pub fn format_cents(amount: u32) -> String {
    let mut buffer = itoa::Buffer::new();
    buffer.format(amount).to_owned()
}

#[cfg(test)]
mod tests {
    use super::{apply_discount, format_cents};

    #[test]
    fn computes_valid_discounts() {
        assert_eq!(apply_discount(200, 15), Ok(170));
        assert_eq!(apply_discount(0, 0), Ok(0));
        assert_eq!(apply_discount(100, 100), Ok(0));
        assert_eq!(format_cents(170), "170");
    }

    #[test]
    fn rejects_invalid_or_overflow_inputs() {
        assert!(apply_discount(100, 101).is_err());
        assert!(apply_discount(u32::MAX, 2).is_err());
    }
}
