use crate::AppWindow;
use projection_ui_host_runtime::PatchOp;
use slint::ComponentHandle;
use serde_json::Value;

pub fn apply_render(ui: &AppWindow, vm: &Value) -> Result<(), String> {
    let screen_vm = vm.pointer("/screen/vm").and_then(Value::as_object);
    let g = ui.global::<crate::CounterState>();
        set_count_from_vm(&g, screen_vm)?;
    bump_vm_rev(ui);
    Ok(())
}

pub fn apply_patch(ui: &AppWindow, ops: &[PatchOp], _vm: &Value) -> Result<(), String> {

    let g = ui.global::<crate::CounterState>();
    for op in ops {
        match op {
            PatchOp::Replace { path, value } | PatchOp::Add { path, value } => {
                let field_path = path.strip_prefix("/screen/vm").unwrap_or(path);
                  if field_path == "/count" {
                      set_count_from_value(&g, path, value)?;
                  }

            }
            PatchOp::Remove { path } => {
                let field_path = path.strip_prefix("/screen/vm").unwrap_or(path);
                  if field_path == "/count" {
                      set_count_default(&g);
                  }

            }
            // Forward-compat envelope: unknown op_types are
            // logged + skipped at the outer Patch handler. This
            // arm exists so the generated code still type-checks
            // when PatchOp gains future variants.
            PatchOp::Unknown { .. } => {}
        }
    }

    bump_vm_rev(ui);
    Ok(())
}

fn set_count_from_vm(
    g: &crate::CounterState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("count")) {
        return set_count_from_value(g, "/screen/vm/count", value);
    }

    set_count_default(g);
    Ok(())
}

fn set_count_from_value(g: &crate::CounterState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_count(casted);
    Ok(())

}

fn set_count_default(g: &crate::CounterState) {
    g.set_count(i32::try_from(0i64).unwrap_or_default());
}


fn bump_vm_rev(ui: &AppWindow) {
    let next = ui.get_vm_rev().wrapping_add(1);
    ui.set_vm_rev(next);
}

fn parse_integer(value: &Value, path: &str) -> Result<i64, String> {
    value
        .as_i64()
        .ok_or_else(|| format!("expected integer at path {path}"))
}


