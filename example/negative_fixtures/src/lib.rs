/// Deliberately triggers clippy::eq_op and unused variable warnings (must fail -D warnings).
pub fn bad_clippy(x: i32) -> bool {
    let unused_val = 42;
    x == x
}
