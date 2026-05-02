//! User-authored Projection hooks.
//!
//! A `#[hook]` function is a pure Rust function Slint can invoke on a
//! background thread. The build-time scanner turns each hook into a Slint
//! global with `invoke(args...)`, `result`, `loading`, and `error`.
//!
//! See docs/hooks.md in the projection repo for the full guide.
//!
//! # Example
//!
//! ```ignore
//! use projection_ui_host_runtime::hook;
//! use slint::SharedString;
//!
//! #[hook]
//! pub fn uppercase(text: SharedString) -> SharedString {
//!     text.to_uppercase().into()
//! }
//! ```

#[allow(unused_imports)]
use projection_ui_host_runtime::hook;
