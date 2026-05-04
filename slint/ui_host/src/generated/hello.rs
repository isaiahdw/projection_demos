use crate::AppWindow;
use projection_ui_host_runtime::PatchOp;
use slint::ComponentHandle;
use serde_json::Value;

pub fn apply_render(ui: &AppWindow, vm: &Value) -> Result<(), String> {
    let screen_vm = vm.pointer("/screen/vm").and_then(Value::as_object);
    let g = ui.global::<crate::HelloState>();
        set_greeting_from_vm(&g, screen_vm)?;
    bump_vm_rev(ui);
    Ok(())
}

pub fn apply_patch(ui: &AppWindow, ops: &[PatchOp], _vm: &Value) -> Result<(), String> {

    let g = ui.global::<crate::HelloState>();
    for op in ops {
        match op {
            PatchOp::Replace { path, value } | PatchOp::Add { path, value } => {
                let field_path = path.strip_prefix("/screen/vm").unwrap_or(path);
                  if field_path == "/greeting" {
                      set_greeting_from_value(&g, path, value)?;
                  }

            }
            PatchOp::Remove { path } => {
                let field_path = path.strip_prefix("/screen/vm").unwrap_or(path);
                  if field_path == "/greeting" {
                      set_greeting_default(&g);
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

fn set_greeting_from_vm(
    g: &crate::HelloState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("greeting")) {
        return set_greeting_from_value(g, "/screen/vm/greeting", value);
    }

    set_greeting_default(g);
    Ok(())
}

fn set_greeting_from_value(g: &crate::HelloState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_string(value, path)?;
    g.set_greeting(parsed.into());
    Ok(())

}

fn set_greeting_default(g: &crate::HelloState) {
    g.set_greeting("Hello, Projection!".into());
}


fn bump_vm_rev(ui: &AppWindow) {
    let next = ui.get_vm_rev().wrapping_add(1);
    ui.set_vm_rev(next);
}

fn parse_string(value: &Value, path: &str) -> Result<String, String> {
    value
        .as_str()
        .map(ToOwned::to_owned)
        .ok_or_else(|| format!("expected string at path {path}"))
}


