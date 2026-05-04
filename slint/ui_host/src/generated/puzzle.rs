use crate::AppWindow;
use projection_ui_host_runtime::PatchOp;
use slint::ComponentHandle;
use serde_json::Value;

pub fn apply_render(ui: &AppWindow, vm: &Value) -> Result<(), String> {
    let screen_vm = vm.pointer("/screen/vm").and_then(Value::as_object);
    let g = ui.global::<crate::PuzzleState>();
        set_auto_solving_from_vm(&g, screen_vm)?;
        set_moves_from_vm(&g, screen_vm)?;
        set_running_from_vm(&g, screen_vm)?;
        set_seconds_from_vm(&g, screen_vm)?;
        set_won_from_vm(&g, screen_vm)?;
        let component_action_button = screen_vm
            .and_then(|root| root.get("action_button"))
            .and_then(Value::as_object);
        set_action_button_border_radius_from_component(&g, component_action_button)?;
        set_action_button_font_size_from_component(&g, component_action_button)?;
        set_action_button_font_weight_from_component(&g, component_action_button)?;
        set_action_button_height_from_component(&g, component_action_button)?;

        let component_board = screen_vm
            .and_then(|root| root.get("board"))
            .and_then(Value::as_object);
        set_board_hint_from_from_component(&g, component_board)?;
        set_board_hint_to_from_component(&g, component_board)?;
        set_board_tile_crop_x_from_component(&g, component_board)?;
        set_board_tile_crop_y_from_component(&g, component_board)?;
        set_board_tile_labels_from_component(&g, component_board)?;
        set_board_tiles_from_component(&g, component_board)?;

        let component_sidebar = screen_vm
            .and_then(|root| root.get("sidebar"))
            .and_then(Value::as_object);
        set_sidebar_high_scores_from_component(&g, component_sidebar)?;
        set_sidebar_hint_text_from_component(&g, component_sidebar)?;
        set_sidebar_solver_status_from_component(&g, component_sidebar)?;
        set_sidebar_status_text_from_component(&g, component_sidebar)?;

        let component_tile_cell = screen_vm
            .and_then(|root| root.get("tile_cell"))
            .and_then(Value::as_object);
        set_tile_cell_board_padding_from_component(&g, component_tile_cell)?;
        set_tile_cell_border_radius_from_component(&g, component_tile_cell)?;
        set_tile_cell_border_width_from_component(&g, component_tile_cell)?;
        set_tile_cell_font_size_from_component(&g, component_tile_cell)?;
        set_tile_cell_font_weight_from_component(&g, component_tile_cell)?;
        set_tile_cell_gap_from_component(&g, component_tile_cell)?;
        set_tile_cell_size_from_component(&g, component_tile_cell)?;

    bump_vm_rev(ui);
    Ok(())
}

pub fn apply_patch(ui: &AppWindow, ops: &[PatchOp], _vm: &Value) -> Result<(), String> {

    let g = ui.global::<crate::PuzzleState>();
    for op in ops {
        match op {
            PatchOp::Replace { path, value } | PatchOp::Add { path, value } => {
                let field_path = path.strip_prefix("/screen/vm").unwrap_or(path);
                  if field_path == "/auto_solving" {
                      set_auto_solving_from_value(&g, path, value)?;
                  }

                  if field_path == "/moves" {
                      set_moves_from_value(&g, path, value)?;
                  }

                  if field_path == "/running" {
                      set_running_from_value(&g, path, value)?;
                  }

                  if field_path == "/seconds" {
                      set_seconds_from_value(&g, path, value)?;
                  }

                  if field_path == "/won" {
                      set_won_from_value(&g, path, value)?;
                  }

                  if field_path == "/action_button/border_radius" {
                      set_action_button_border_radius_from_value(&g, path, value)?;
                  }

                  if field_path == "/action_button/font_size" {
                      set_action_button_font_size_from_value(&g, path, value)?;
                  }

                  if field_path == "/action_button/font_weight" {
                      set_action_button_font_weight_from_value(&g, path, value)?;
                  }

                  if field_path == "/action_button/height" {
                      set_action_button_height_from_value(&g, path, value)?;
                  }

                  if field_path == "/board/hint_from" {
                      set_board_hint_from_from_value(&g, path, value)?;
                  }

                  if field_path == "/board/hint_to" {
                      set_board_hint_to_from_value(&g, path, value)?;
                  }

                  if field_path == "/board/tile_crop_x" {
                      set_board_tile_crop_x_from_value(&g, path, value)?;
                  }

                  if field_path == "/board/tile_crop_y" {
                      set_board_tile_crop_y_from_value(&g, path, value)?;
                  }

                  if field_path == "/board/tile_labels" {
                      set_board_tile_labels_from_value(&g, path, value)?;
                  }

                  if field_path == "/board/tiles" {
                      set_board_tiles_from_value(&g, path, value)?;
                  }

                  if field_path == "/sidebar/high_scores" {
                      set_sidebar_high_scores_from_value(&g, path, value)?;
                  }

                  if field_path == "/sidebar/hint_text" {
                      set_sidebar_hint_text_from_value(&g, path, value)?;
                  }

                  if field_path == "/sidebar/solver_status" {
                      set_sidebar_solver_status_from_value(&g, path, value)?;
                  }

                  if field_path == "/sidebar/status_text" {
                      set_sidebar_status_text_from_value(&g, path, value)?;
                  }

                  if field_path == "/tile_cell/board_padding" {
                      set_tile_cell_board_padding_from_value(&g, path, value)?;
                  }

                  if field_path == "/tile_cell/border_radius" {
                      set_tile_cell_border_radius_from_value(&g, path, value)?;
                  }

                  if field_path == "/tile_cell/border_width" {
                      set_tile_cell_border_width_from_value(&g, path, value)?;
                  }

                  if field_path == "/tile_cell/font_size" {
                      set_tile_cell_font_size_from_value(&g, path, value)?;
                  }

                  if field_path == "/tile_cell/font_weight" {
                      set_tile_cell_font_weight_from_value(&g, path, value)?;
                  }

                  if field_path == "/tile_cell/gap" {
                      set_tile_cell_gap_from_value(&g, path, value)?;
                  }

                  if field_path == "/tile_cell/size" {
                      set_tile_cell_size_from_value(&g, path, value)?;
                  }

                  if field_path == "/action_button" {
                      let component_action_button = value.as_object();
                      set_action_button_border_radius_from_component(&g, component_action_button)?;
                      set_action_button_font_size_from_component(&g, component_action_button)?;
                      set_action_button_font_weight_from_component(&g, component_action_button)?;
                      set_action_button_height_from_component(&g, component_action_button)?;
                  }

                  if field_path == "/board" {
                      let component_board = value.as_object();
                      set_board_hint_from_from_component(&g, component_board)?;
                      set_board_hint_to_from_component(&g, component_board)?;
                      set_board_tile_crop_x_from_component(&g, component_board)?;
                      set_board_tile_crop_y_from_component(&g, component_board)?;
                      set_board_tile_labels_from_component(&g, component_board)?;
                      set_board_tiles_from_component(&g, component_board)?;
                  }

                  if field_path == "/sidebar" {
                      let component_sidebar = value.as_object();
                      set_sidebar_high_scores_from_component(&g, component_sidebar)?;
                      set_sidebar_hint_text_from_component(&g, component_sidebar)?;
                      set_sidebar_solver_status_from_component(&g, component_sidebar)?;
                      set_sidebar_status_text_from_component(&g, component_sidebar)?;
                  }

                  if field_path == "/tile_cell" {
                      let component_tile_cell = value.as_object();
                      set_tile_cell_board_padding_from_component(&g, component_tile_cell)?;
                      set_tile_cell_border_radius_from_component(&g, component_tile_cell)?;
                      set_tile_cell_border_width_from_component(&g, component_tile_cell)?;
                      set_tile_cell_font_size_from_component(&g, component_tile_cell)?;
                      set_tile_cell_font_weight_from_component(&g, component_tile_cell)?;
                      set_tile_cell_gap_from_component(&g, component_tile_cell)?;
                      set_tile_cell_size_from_component(&g, component_tile_cell)?;
                  }

            }
            PatchOp::Remove { path } => {
                let field_path = path.strip_prefix("/screen/vm").unwrap_or(path);
                  if field_path == "/auto_solving" {
                      set_auto_solving_default(&g);
                  }

                  if field_path == "/moves" {
                      set_moves_default(&g);
                  }

                  if field_path == "/running" {
                      set_running_default(&g);
                  }

                  if field_path == "/seconds" {
                      set_seconds_default(&g);
                  }

                  if field_path == "/won" {
                      set_won_default(&g);
                  }

                  if field_path == "/action_button/border_radius" {
                      set_action_button_border_radius_default(&g);
                  }

                  if field_path == "/action_button/font_size" {
                      set_action_button_font_size_default(&g);
                  }

                  if field_path == "/action_button/font_weight" {
                      set_action_button_font_weight_default(&g);
                  }

                  if field_path == "/action_button/height" {
                      set_action_button_height_default(&g);
                  }

                  if field_path == "/board/hint_from" {
                      set_board_hint_from_default(&g);
                  }

                  if field_path == "/board/hint_to" {
                      set_board_hint_to_default(&g);
                  }

                  if field_path == "/board/tile_crop_x" {
                      set_board_tile_crop_x_default(&g);
                  }

                  if field_path == "/board/tile_crop_y" {
                      set_board_tile_crop_y_default(&g);
                  }

                  if field_path == "/board/tile_labels" {
                      set_board_tile_labels_default(&g);
                  }

                  if field_path == "/board/tiles" {
                      set_board_tiles_default(&g);
                  }

                  if field_path == "/sidebar/high_scores" {
                      set_sidebar_high_scores_default(&g);
                  }

                  if field_path == "/sidebar/hint_text" {
                      set_sidebar_hint_text_default(&g);
                  }

                  if field_path == "/sidebar/solver_status" {
                      set_sidebar_solver_status_default(&g);
                  }

                  if field_path == "/sidebar/status_text" {
                      set_sidebar_status_text_default(&g);
                  }

                  if field_path == "/tile_cell/board_padding" {
                      set_tile_cell_board_padding_default(&g);
                  }

                  if field_path == "/tile_cell/border_radius" {
                      set_tile_cell_border_radius_default(&g);
                  }

                  if field_path == "/tile_cell/border_width" {
                      set_tile_cell_border_width_default(&g);
                  }

                  if field_path == "/tile_cell/font_size" {
                      set_tile_cell_font_size_default(&g);
                  }

                  if field_path == "/tile_cell/font_weight" {
                      set_tile_cell_font_weight_default(&g);
                  }

                  if field_path == "/tile_cell/gap" {
                      set_tile_cell_gap_default(&g);
                  }

                  if field_path == "/tile_cell/size" {
                      set_tile_cell_size_default(&g);
                  }

                  if field_path == "/action_button" {
                      set_action_button_border_radius_default(&g);
                      set_action_button_font_size_default(&g);
                      set_action_button_font_weight_default(&g);
                      set_action_button_height_default(&g);
                  }

                  if field_path == "/board" {
                      set_board_hint_from_default(&g);
                      set_board_hint_to_default(&g);
                      set_board_tile_crop_x_default(&g);
                      set_board_tile_crop_y_default(&g);
                      set_board_tile_labels_default(&g);
                      set_board_tiles_default(&g);
                  }

                  if field_path == "/sidebar" {
                      set_sidebar_high_scores_default(&g);
                      set_sidebar_hint_text_default(&g);
                      set_sidebar_solver_status_default(&g);
                      set_sidebar_status_text_default(&g);
                  }

                  if field_path == "/tile_cell" {
                      set_tile_cell_board_padding_default(&g);
                      set_tile_cell_border_radius_default(&g);
                      set_tile_cell_border_width_default(&g);
                      set_tile_cell_font_size_default(&g);
                      set_tile_cell_font_weight_default(&g);
                      set_tile_cell_gap_default(&g);
                      set_tile_cell_size_default(&g);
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

fn set_auto_solving_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("auto_solving")) {
        return set_auto_solving_from_value(g, "/screen/vm/auto_solving", value);
    }

    set_auto_solving_default(g);
    Ok(())
}

fn set_auto_solving_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_bool(value, path)?;
    g.set_auto_solving(parsed);
    Ok(())

}

fn set_auto_solving_default(g: &crate::PuzzleState) {
    g.set_auto_solving(false);
}

fn set_moves_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("moves")) {
        return set_moves_from_value(g, "/screen/vm/moves", value);
    }

    set_moves_default(g);
    Ok(())
}

fn set_moves_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_moves(casted);
    Ok(())

}

fn set_moves_default(g: &crate::PuzzleState) {
    g.set_moves(i32::try_from(0i64).unwrap_or_default());
}

fn set_running_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("running")) {
        return set_running_from_value(g, "/screen/vm/running", value);
    }

    set_running_default(g);
    Ok(())
}

fn set_running_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_bool(value, path)?;
    g.set_running(parsed);
    Ok(())

}

fn set_running_default(g: &crate::PuzzleState) {
    g.set_running(false);
}

fn set_seconds_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("seconds")) {
        return set_seconds_from_value(g, "/screen/vm/seconds", value);
    }

    set_seconds_default(g);
    Ok(())
}

fn set_seconds_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_seconds(casted);
    Ok(())

}

fn set_seconds_default(g: &crate::PuzzleState) {
    g.set_seconds(i32::try_from(0i64).unwrap_or_default());
}

fn set_won_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("won")) {
        return set_won_from_value(g, "/screen/vm/won", value);
    }

    set_won_default(g);
    Ok(())
}

fn set_won_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_bool(value, path)?;
    g.set_won(parsed);
    Ok(())

}

fn set_won_default(g: &crate::PuzzleState) {
    g.set_won(false);
}

fn set_action_button_border_radius_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("border_radius")) {
        return set_action_button_border_radius_from_value(g, "/screen/vm/action_button/border_radius", value);
    }

    set_action_button_border_radius_default(g);
    Ok(())
}

fn set_action_button_border_radius_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_action_button_border_radius(casted);
    Ok(())

}

fn set_action_button_border_radius_default(g: &crate::PuzzleState) {
    g.set_action_button_border_radius(i32::try_from(6i64).unwrap_or_default());
}

fn set_action_button_font_size_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("font_size")) {
        return set_action_button_font_size_from_value(g, "/screen/vm/action_button/font_size", value);
    }

    set_action_button_font_size_default(g);
    Ok(())
}

fn set_action_button_font_size_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_action_button_font_size(casted);
    Ok(())

}

fn set_action_button_font_size_default(g: &crate::PuzzleState) {
    g.set_action_button_font_size(i32::try_from(12i64).unwrap_or_default());
}

fn set_action_button_font_weight_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("font_weight")) {
        return set_action_button_font_weight_from_value(g, "/screen/vm/action_button/font_weight", value);
    }

    set_action_button_font_weight_default(g);
    Ok(())
}

fn set_action_button_font_weight_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_action_button_font_weight(casted);
    Ok(())

}

fn set_action_button_font_weight_default(g: &crate::PuzzleState) {
    g.set_action_button_font_weight(i32::try_from(600i64).unwrap_or_default());
}

fn set_action_button_height_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("height")) {
        return set_action_button_height_from_value(g, "/screen/vm/action_button/height", value);
    }

    set_action_button_height_default(g);
    Ok(())
}

fn set_action_button_height_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_action_button_height(casted);
    Ok(())

}

fn set_action_button_height_default(g: &crate::PuzzleState) {
    g.set_action_button_height(i32::try_from(34i64).unwrap_or_default());
}

fn set_board_hint_from_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("hint_from")) {
        return set_board_hint_from_from_value(g, "/screen/vm/board/hint_from", value);
    }

    set_board_hint_from_default(g);
    Ok(())
}

fn set_board_hint_from_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_board_hint_from(casted);
    Ok(())

}

fn set_board_hint_from_default(g: &crate::PuzzleState) {
    g.set_board_hint_from(i32::try_from(99i64).unwrap_or_default());
}

fn set_board_hint_to_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("hint_to")) {
        return set_board_hint_to_from_value(g, "/screen/vm/board/hint_to", value);
    }

    set_board_hint_to_default(g);
    Ok(())
}

fn set_board_hint_to_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_board_hint_to(casted);
    Ok(())

}

fn set_board_hint_to_default(g: &crate::PuzzleState) {
    g.set_board_hint_to(i32::try_from(99i64).unwrap_or_default());
}

fn set_board_tile_crop_x_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("tile_crop_x")) {
        return set_board_tile_crop_x_from_value(g, "/screen/vm/board/tile_crop_x", value);
    }

    set_board_tile_crop_x_default(g);
    Ok(())
}

fn set_board_tile_crop_x_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer_list(value, path)?;
    let values = parsed
    .into_iter()
    .map(|entry| {
        i32::try_from(entry)
            .map_err(|_| format!("value out of range for Slint int at path {path}: {entry}"))
    })
    .collect::<Result<Vec<i32>, String>>()?;
let model = slint::VecModel::from(values);

    g.set_board_tile_crop_x(slint::ModelRc::new(model));
    Ok(())

}

fn set_board_tile_crop_x_default(g: &crate::PuzzleState) {
    g.set_board_tile_crop_x(slint::ModelRc::new(slint::VecModel::from(vec![i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default()])));
}

fn set_board_tile_crop_y_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("tile_crop_y")) {
        return set_board_tile_crop_y_from_value(g, "/screen/vm/board/tile_crop_y", value);
    }

    set_board_tile_crop_y_default(g);
    Ok(())
}

fn set_board_tile_crop_y_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer_list(value, path)?;
    let values = parsed
    .into_iter()
    .map(|entry| {
        i32::try_from(entry)
            .map_err(|_| format!("value out of range for Slint int at path {path}: {entry}"))
    })
    .collect::<Result<Vec<i32>, String>>()?;
let model = slint::VecModel::from(values);

    g.set_board_tile_crop_y(slint::ModelRc::new(model));
    Ok(())

}

fn set_board_tile_crop_y_default(g: &crate::PuzzleState) {
    g.set_board_tile_crop_y(slint::ModelRc::new(slint::VecModel::from(vec![i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default()])));
}

fn set_board_tile_labels_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("tile_labels")) {
        return set_board_tile_labels_from_value(g, "/screen/vm/board/tile_labels", value);
    }

    set_board_tile_labels_default(g);
    Ok(())
}

fn set_board_tile_labels_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_string_list(value, path)?;
    let model = slint::VecModel::from(
    parsed
        .into_iter()
        .map(slint::SharedString::from)
        .collect::<Vec<slint::SharedString>>(),
);

    g.set_board_tile_labels(slint::ModelRc::new(model));
    Ok(())

}

fn set_board_tile_labels_default(g: &crate::PuzzleState) {
    g.set_board_tile_labels(slint::ModelRc::new(slint::VecModel::from(vec!["1".into(), "2".into(), "3".into(), "4".into(), "5".into(), "6".into(), "7".into(), "8".into(), "9".into(), "10".into(), "11".into(), "12".into(), "13".into(), "14".into(), "15".into(), "".into()])));
}

fn set_board_tiles_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("tiles")) {
        return set_board_tiles_from_value(g, "/screen/vm/board/tiles", value);
    }

    set_board_tiles_default(g);
    Ok(())
}

fn set_board_tiles_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer_list(value, path)?;
    let values = parsed
    .into_iter()
    .map(|entry| {
        i32::try_from(entry)
            .map_err(|_| format!("value out of range for Slint int at path {path}: {entry}"))
    })
    .collect::<Result<Vec<i32>, String>>()?;
let model = slint::VecModel::from(values);

    g.set_board_tiles(slint::ModelRc::new(model));
    Ok(())

}

fn set_board_tiles_default(g: &crate::PuzzleState) {
    g.set_board_tiles(slint::ModelRc::new(slint::VecModel::from(vec![i32::try_from(1i64).unwrap_or_default(), i32::try_from(2i64).unwrap_or_default(), i32::try_from(3i64).unwrap_or_default(), i32::try_from(4i64).unwrap_or_default(), i32::try_from(5i64).unwrap_or_default(), i32::try_from(6i64).unwrap_or_default(), i32::try_from(7i64).unwrap_or_default(), i32::try_from(8i64).unwrap_or_default(), i32::try_from(9i64).unwrap_or_default(), i32::try_from(10i64).unwrap_or_default(), i32::try_from(11i64).unwrap_or_default(), i32::try_from(12i64).unwrap_or_default(), i32::try_from(13i64).unwrap_or_default(), i32::try_from(14i64).unwrap_or_default(), i32::try_from(15i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default()])));
}

fn set_sidebar_high_scores_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("high_scores")) {
        return set_sidebar_high_scores_from_value(g, "/screen/vm/sidebar/high_scores", value);
    }

    set_sidebar_high_scores_default(g);
    Ok(())
}

fn set_sidebar_high_scores_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_string_list(value, path)?;
    let model = slint::VecModel::from(
    parsed
        .into_iter()
        .map(slint::SharedString::from)
        .collect::<Vec<slint::SharedString>>(),
);

    g.set_sidebar_high_scores(slint::ModelRc::new(model));
    Ok(())

}

fn set_sidebar_high_scores_default(g: &crate::PuzzleState) {
    g.set_sidebar_high_scores(slint::ModelRc::new(slint::VecModel::from(vec![])));
}

fn set_sidebar_hint_text_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("hint_text")) {
        return set_sidebar_hint_text_from_value(g, "/screen/vm/sidebar/hint_text", value);
    }

    set_sidebar_hint_text_default(g);
    Ok(())
}

fn set_sidebar_hint_text_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_string(value, path)?;
    g.set_sidebar_hint_text(parsed.into());
    Ok(())

}

fn set_sidebar_hint_text_default(g: &crate::PuzzleState) {
    g.set_sidebar_hint_text("".into());
}

fn set_sidebar_solver_status_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("solver_status")) {
        return set_sidebar_solver_status_from_value(g, "/screen/vm/sidebar/solver_status", value);
    }

    set_sidebar_solver_status_default(g);
    Ok(())
}

fn set_sidebar_solver_status_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_string(value, path)?;
    g.set_sidebar_solver_status(parsed.into());
    Ok(())

}

fn set_sidebar_solver_status_default(g: &crate::PuzzleState) {
    g.set_sidebar_solver_status("Solver: idle".into());
}

fn set_sidebar_status_text_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("status_text")) {
        return set_sidebar_status_text_from_value(g, "/screen/vm/sidebar/status_text", value);
    }

    set_sidebar_status_text_default(g);
    Ok(())
}

fn set_sidebar_status_text_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_string(value, path)?;
    g.set_sidebar_status_text(parsed.into());
    Ok(())

}

fn set_sidebar_status_text_default(g: &crate::PuzzleState) {
    g.set_sidebar_status_text("".into());
}

fn set_tile_cell_board_padding_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("board_padding")) {
        return set_tile_cell_board_padding_from_value(g, "/screen/vm/tile_cell/board_padding", value);
    }

    set_tile_cell_board_padding_default(g);
    Ok(())
}

fn set_tile_cell_board_padding_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_tile_cell_board_padding(casted);
    Ok(())

}

fn set_tile_cell_board_padding_default(g: &crate::PuzzleState) {
    g.set_tile_cell_board_padding(i32::try_from(8i64).unwrap_or_default());
}

fn set_tile_cell_border_radius_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("border_radius")) {
        return set_tile_cell_border_radius_from_value(g, "/screen/vm/tile_cell/border_radius", value);
    }

    set_tile_cell_border_radius_default(g);
    Ok(())
}

fn set_tile_cell_border_radius_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_tile_cell_border_radius(casted);
    Ok(())

}

fn set_tile_cell_border_radius_default(g: &crate::PuzzleState) {
    g.set_tile_cell_border_radius(i32::try_from(6i64).unwrap_or_default());
}

fn set_tile_cell_border_width_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("border_width")) {
        return set_tile_cell_border_width_from_value(g, "/screen/vm/tile_cell/border_width", value);
    }

    set_tile_cell_border_width_default(g);
    Ok(())
}

fn set_tile_cell_border_width_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_tile_cell_border_width(casted);
    Ok(())

}

fn set_tile_cell_border_width_default(g: &crate::PuzzleState) {
    g.set_tile_cell_border_width(i32::try_from(1i64).unwrap_or_default());
}

fn set_tile_cell_font_size_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("font_size")) {
        return set_tile_cell_font_size_from_value(g, "/screen/vm/tile_cell/font_size", value);
    }

    set_tile_cell_font_size_default(g);
    Ok(())
}

fn set_tile_cell_font_size_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_tile_cell_font_size(casted);
    Ok(())

}

fn set_tile_cell_font_size_default(g: &crate::PuzzleState) {
    g.set_tile_cell_font_size(i32::try_from(16i64).unwrap_or_default());
}

fn set_tile_cell_font_weight_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("font_weight")) {
        return set_tile_cell_font_weight_from_value(g, "/screen/vm/tile_cell/font_weight", value);
    }

    set_tile_cell_font_weight_default(g);
    Ok(())
}

fn set_tile_cell_font_weight_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_tile_cell_font_weight(casted);
    Ok(())

}

fn set_tile_cell_font_weight_default(g: &crate::PuzzleState) {
    g.set_tile_cell_font_weight(i32::try_from(700i64).unwrap_or_default());
}

fn set_tile_cell_gap_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("gap")) {
        return set_tile_cell_gap_from_value(g, "/screen/vm/tile_cell/gap", value);
    }

    set_tile_cell_gap_default(g);
    Ok(())
}

fn set_tile_cell_gap_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_tile_cell_gap(casted);
    Ok(())

}

fn set_tile_cell_gap_default(g: &crate::PuzzleState) {
    g.set_tile_cell_gap(i32::try_from(6i64).unwrap_or_default());
}

fn set_tile_cell_size_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("size")) {
        return set_tile_cell_size_from_value(g, "/screen/vm/tile_cell/size", value);
    }

    set_tile_cell_size_default(g);
    Ok(())
}

fn set_tile_cell_size_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_tile_cell_size(casted);
    Ok(())

}

fn set_tile_cell_size_default(g: &crate::PuzzleState) {
    g.set_tile_cell_size(i32::try_from(52i64).unwrap_or_default());
}


fn bump_vm_rev(ui: &AppWindow) {
    let next = ui.get_vm_rev().wrapping_add(1);
    ui.set_vm_rev(next);
}

fn parse_bool(value: &Value, path: &str) -> Result<bool, String> {
    value
        .as_bool()
        .ok_or_else(|| format!("expected bool at path {path}"))
}

fn parse_integer(value: &Value, path: &str) -> Result<i64, String> {
    value
        .as_i64()
        .ok_or_else(|| format!("expected integer at path {path}"))
}

fn parse_string(value: &Value, path: &str) -> Result<String, String> {
    value
        .as_str()
        .map(ToOwned::to_owned)
        .ok_or_else(|| format!("expected string at path {path}"))
}

fn parse_integer_list(value: &Value, path: &str) -> Result<Vec<i64>, String> {
    let items = value
        .as_array()
        .ok_or_else(|| format!("expected list at path {path}"))?;

    items
        .iter()
        .enumerate()
        .map(|(index, entry)| {
            entry
                .as_i64()
                .ok_or_else(|| format!("expected integer at path {path}[{index}]"))
        })
        .collect()
}

fn parse_string_list(value: &Value, path: &str) -> Result<Vec<String>, String> {
    let items = value
        .as_array()
        .ok_or_else(|| format!("expected list at path {path}"))?;

    items
        .iter()
        .enumerate()
        .map(|(index, entry)| {
            entry
                .as_str()
                .map(ToOwned::to_owned)
                .ok_or_else(|| format!("expected string at path {path}[{index}]"))
        })
        .collect()
}


