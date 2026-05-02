use crate::AppWindow;
use projection_ui_host_runtime::PatchOp;
use serde_json::Value;

#[rustfmt::skip]
pub mod counter;
#[rustfmt::skip]
pub mod hello;
#[rustfmt::skip]
pub mod puzzle;


#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum ScreenId {
    #[default]
    Counter,
    Hello,
    Puzzle,
}

fn screen_id_from_vm(vm: &Value) -> ScreenId {
    match vm.pointer("/screen/name").and_then(Value::as_str) {
        Some("counter") => ScreenId::Counter,
        Some("hello") => ScreenId::Hello,
        Some("puzzle") => ScreenId::Puzzle,
        // Fallthrough: unknown screen names map to the first screen as a safe default.
        _ => ScreenId::Counter,
    }
}

pub fn apply_render(ui: &AppWindow, vm: &Value) -> Result<ScreenId, String> {
    let screen_id = screen_id_from_vm(vm);

    match screen_id {
        ScreenId::Counter => counter::apply_render(ui, vm),
        ScreenId::Hello => hello::apply_render(ui, vm),
        ScreenId::Puzzle => puzzle::apply_render(ui, vm),
    }?;

    Ok(screen_id)
}

pub fn apply_patch(ui: &AppWindow, screen_id: ScreenId, ops: &[PatchOp], vm: &Value) -> Result<(), String> {
    match screen_id {
        ScreenId::Counter => counter::apply_patch(ui, ops, vm),
        ScreenId::Hello => hello::apply_patch(ui, ops, vm),
        ScreenId::Puzzle => puzzle::apply_patch(ui, ops, vm),
    }
}

pub fn apply_app_render(_ui: &AppWindow, _vm: &Value) -> Result<(), String> {
    Ok(())
}

pub fn apply_app_patch(_ui: &AppWindow, _ops: &[PatchOp], _vm: &Value) -> Result<(), String> {
    Ok(())
}

