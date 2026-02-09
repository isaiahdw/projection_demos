use crate::AppWindow;
use projection_ui_host_runtime::PatchOp;
use slint::ComponentHandle;
use serde_json::Value;

pub fn apply_render(ui: &AppWindow, vm: &Value) -> Result<(), String> {
    let screen_vm = vm.pointer("/screen/vm").and_then(Value::as_object);
    let g = ui.global::<crate::PuzzleState>();
        set_auto_solving_from_vm(&g, screen_vm)?;
        set_auto_step_token_from_vm(&g, screen_vm)?;
        set_high_scores_from_vm(&g, screen_vm)?;
        set_hint_from_from_vm(&g, screen_vm)?;
        set_hint_text_from_vm(&g, screen_vm)?;
        set_hint_to_from_vm(&g, screen_vm)?;
        set_last_auto_step_ms_from_vm(&g, screen_vm)?;
        set_last_second_tick_ms_from_vm(&g, screen_vm)?;
        set_moves_from_vm(&g, screen_vm)?;
        set_recent_games_data_from_vm(&g, screen_vm)?;
        set_running_from_vm(&g, screen_vm)?;
        set_seconds_from_vm(&g, screen_vm)?;
        set_solver_ctx_last_from_from_vm(&g, screen_vm)?;
        set_solver_ctx_last_to_from_vm(&g, screen_vm)?;
        set_solver_ctx_steps_from_vm(&g, screen_vm)?;
        set_solver_mode_from_vm(&g, screen_vm)?;
        set_solver_status_from_vm(&g, screen_vm)?;
        set_solver_task_pending_from_vm(&g, screen_vm)?;
        set_solver_task_token_from_vm(&g, screen_vm)?;
        set_status_text_from_vm(&g, screen_vm)?;
        set_step_ms_from_vm(&g, screen_vm)?;
        set_tiles_from_vm(&g, screen_vm)?;
        set_won_from_vm(&g, screen_vm)?;
        let component_action_button = screen_vm
            .and_then(|root| root.get("action_button"))
            .and_then(Value::as_object);
        set_action_button_border_radius_from_component(&g, component_action_button)?;
        set_action_button_font_size_from_component(&g, component_action_button)?;
        set_action_button_font_weight_from_component(&g, component_action_button)?;
        set_action_button_height_from_component(&g, component_action_button)?;

        let component_floating_tile = screen_vm
            .and_then(|root| root.get("floating_tile"))
            .and_then(Value::as_object);
        set_floating_tile_border_radius_from_component(&g, component_floating_tile)?;
        set_floating_tile_border_width_from_component(&g, component_floating_tile)?;
        set_floating_tile_font_size_from_component(&g, component_floating_tile)?;
        set_floating_tile_font_weight_from_component(&g, component_floating_tile)?;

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

        apply_id_table_tile_table_from_vm(&g, screen_vm)?;
    bump_vm_rev(ui);
    Ok(())
}

pub fn apply_patch(ui: &AppWindow, ops: &[PatchOp], vm: &Value) -> Result<(), String> {
    let screen_vm = vm.pointer("/screen/vm").and_then(Value::as_object);

    let g = ui.global::<crate::PuzzleState>();
    for op in ops {
        match op {
            PatchOp::Replace { path, value } | PatchOp::Add { path, value } => {
                let field_path = path.strip_prefix("/screen/vm").unwrap_or(path);
                  if field_path == "/auto_solving" {
                      set_auto_solving_from_value(&g, path, value)?;
                  }

                  if field_path == "/auto_step_token" {
                      set_auto_step_token_from_value(&g, path, value)?;
                  }

                  if field_path == "/high_scores" {
                      set_high_scores_from_value(&g, path, value)?;
                  }

                  if field_path == "/hint_from" {
                      set_hint_from_from_value(&g, path, value)?;
                  }

                  if field_path == "/hint_text" {
                      set_hint_text_from_value(&g, path, value)?;
                  }

                  if field_path == "/hint_to" {
                      set_hint_to_from_value(&g, path, value)?;
                  }

                  if field_path == "/last_auto_step_ms" {
                      set_last_auto_step_ms_from_value(&g, path, value)?;
                  }

                  if field_path == "/last_second_tick_ms" {
                      set_last_second_tick_ms_from_value(&g, path, value)?;
                  }

                  if field_path == "/moves" {
                      set_moves_from_value(&g, path, value)?;
                  }

                  if field_path == "/recent_games_data" {
                      set_recent_games_data_from_value(&g, path, value)?;
                  }

                  if field_path == "/running" {
                      set_running_from_value(&g, path, value)?;
                  }

                  if field_path == "/seconds" {
                      set_seconds_from_value(&g, path, value)?;
                  }

                  if field_path == "/solver_ctx_last_from" {
                      set_solver_ctx_last_from_from_value(&g, path, value)?;
                  }

                  if field_path == "/solver_ctx_last_to" {
                      set_solver_ctx_last_to_from_value(&g, path, value)?;
                  }

                  if field_path == "/solver_ctx_steps" {
                      set_solver_ctx_steps_from_value(&g, path, value)?;
                  }

                  if field_path == "/solver_mode" {
                      set_solver_mode_from_value(&g, path, value)?;
                  }

                  if field_path == "/solver_status" {
                      set_solver_status_from_value(&g, path, value)?;
                  }

                  if field_path == "/solver_task_pending" {
                      set_solver_task_pending_from_value(&g, path, value)?;
                  }

                  if field_path == "/solver_task_token" {
                      set_solver_task_token_from_value(&g, path, value)?;
                  }

                  if field_path == "/status_text" {
                      set_status_text_from_value(&g, path, value)?;
                  }

                  if field_path == "/step_ms" {
                      set_step_ms_from_value(&g, path, value)?;
                  }

                  if field_path == "/tiles" {
                      set_tiles_from_value(&g, path, value)?;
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

                  if field_path == "/floating_tile/border_radius" {
                      set_floating_tile_border_radius_from_value(&g, path, value)?;
                  }

                  if field_path == "/floating_tile/border_width" {
                      set_floating_tile_border_width_from_value(&g, path, value)?;
                  }

                  if field_path == "/floating_tile/font_size" {
                      set_floating_tile_font_size_from_value(&g, path, value)?;
                  }

                  if field_path == "/floating_tile/font_weight" {
                      set_floating_tile_font_weight_from_value(&g, path, value)?;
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

                  if field_path == "/floating_tile" {
                      let component_floating_tile = value.as_object();
                      set_floating_tile_border_radius_from_component(&g, component_floating_tile)?;
                      set_floating_tile_border_width_from_component(&g, component_floating_tile)?;
                      set_floating_tile_font_size_from_component(&g, component_floating_tile)?;
                      set_floating_tile_font_weight_from_component(&g, component_floating_tile)?;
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

                  if field_path == "/tile_table" || field_path.starts_with("/tile_table/") {
                      apply_id_table_tile_table_from_vm(&g, screen_vm)?;
                  }

            }
            PatchOp::Remove { path } => {
                let field_path = path.strip_prefix("/screen/vm").unwrap_or(path);
                  if field_path == "/auto_solving" {
                      set_auto_solving_default(&g);
                  }

                  if field_path == "/auto_step_token" {
                      set_auto_step_token_default(&g);
                  }

                  if field_path == "/high_scores" {
                      set_high_scores_default(&g);
                  }

                  if field_path == "/hint_from" {
                      set_hint_from_default(&g);
                  }

                  if field_path == "/hint_text" {
                      set_hint_text_default(&g);
                  }

                  if field_path == "/hint_to" {
                      set_hint_to_default(&g);
                  }

                  if field_path == "/last_auto_step_ms" {
                      set_last_auto_step_ms_default(&g);
                  }

                  if field_path == "/last_second_tick_ms" {
                      set_last_second_tick_ms_default(&g);
                  }

                  if field_path == "/moves" {
                      set_moves_default(&g);
                  }

                  if field_path == "/recent_games_data" {
                      set_recent_games_data_default(&g);
                  }

                  if field_path == "/running" {
                      set_running_default(&g);
                  }

                  if field_path == "/seconds" {
                      set_seconds_default(&g);
                  }

                  if field_path == "/solver_ctx_last_from" {
                      set_solver_ctx_last_from_default(&g);
                  }

                  if field_path == "/solver_ctx_last_to" {
                      set_solver_ctx_last_to_default(&g);
                  }

                  if field_path == "/solver_ctx_steps" {
                      set_solver_ctx_steps_default(&g);
                  }

                  if field_path == "/solver_mode" {
                      set_solver_mode_default(&g);
                  }

                  if field_path == "/solver_status" {
                      set_solver_status_default(&g);
                  }

                  if field_path == "/solver_task_pending" {
                      set_solver_task_pending_default(&g);
                  }

                  if field_path == "/solver_task_token" {
                      set_solver_task_token_default(&g);
                  }

                  if field_path == "/status_text" {
                      set_status_text_default(&g);
                  }

                  if field_path == "/step_ms" {
                      set_step_ms_default(&g);
                  }

                  if field_path == "/tiles" {
                      set_tiles_default(&g);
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

                  if field_path == "/floating_tile/border_radius" {
                      set_floating_tile_border_radius_default(&g);
                  }

                  if field_path == "/floating_tile/border_width" {
                      set_floating_tile_border_width_default(&g);
                  }

                  if field_path == "/floating_tile/font_size" {
                      set_floating_tile_font_size_default(&g);
                  }

                  if field_path == "/floating_tile/font_weight" {
                      set_floating_tile_font_weight_default(&g);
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

                  if field_path == "/floating_tile" {
                      set_floating_tile_border_radius_default(&g);
                      set_floating_tile_border_width_default(&g);
                      set_floating_tile_font_size_default(&g);
                      set_floating_tile_font_weight_default(&g);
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

                  if field_path == "/tile_table" || field_path.starts_with("/tile_table/") {
                      apply_id_table_tile_table_from_vm(&g, screen_vm)?;
                  }

            }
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

fn set_auto_step_token_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("auto_step_token")) {
        return set_auto_step_token_from_value(g, "/screen/vm/auto_step_token", value);
    }

    set_auto_step_token_default(g);
    Ok(())
}

fn set_auto_step_token_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_auto_step_token(casted);
    Ok(())

}

fn set_auto_step_token_default(g: &crate::PuzzleState) {
    g.set_auto_step_token(i32::try_from(0i64).unwrap_or_default());
}

fn set_high_scores_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("high_scores")) {
        return set_high_scores_from_value(g, "/screen/vm/high_scores", value);
    }

    set_high_scores_default(g);
    Ok(())
}

fn set_high_scores_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_string_list(value, path)?;
    let model = slint::VecModel::from(
    parsed
        .into_iter()
        .map(slint::SharedString::from)
        .collect::<Vec<slint::SharedString>>(),
);

    g.set_high_scores(slint::ModelRc::new(model));
    Ok(())

}

fn set_high_scores_default(g: &crate::PuzzleState) {
    g.set_high_scores(slint::ModelRc::new(slint::VecModel::from(vec![])));
}

fn set_hint_from_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("hint_from")) {
        return set_hint_from_from_value(g, "/screen/vm/hint_from", value);
    }

    set_hint_from_default(g);
    Ok(())
}

fn set_hint_from_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_hint_from(casted);
    Ok(())

}

fn set_hint_from_default(g: &crate::PuzzleState) {
    g.set_hint_from(i32::try_from(99i64).unwrap_or_default());
}

fn set_hint_text_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("hint_text")) {
        return set_hint_text_from_value(g, "/screen/vm/hint_text", value);
    }

    set_hint_text_default(g);
    Ok(())
}

fn set_hint_text_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_string(value, path)?;
    g.set_hint_text(parsed.into());
    Ok(())

}

fn set_hint_text_default(g: &crate::PuzzleState) {
    g.set_hint_text("".into());
}

fn set_hint_to_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("hint_to")) {
        return set_hint_to_from_value(g, "/screen/vm/hint_to", value);
    }

    set_hint_to_default(g);
    Ok(())
}

fn set_hint_to_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_hint_to(casted);
    Ok(())

}

fn set_hint_to_default(g: &crate::PuzzleState) {
    g.set_hint_to(i32::try_from(99i64).unwrap_or_default());
}

fn set_last_auto_step_ms_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("last_auto_step_ms")) {
        return set_last_auto_step_ms_from_value(g, "/screen/vm/last_auto_step_ms", value);
    }

    set_last_auto_step_ms_default(g);
    Ok(())
}

fn set_last_auto_step_ms_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_last_auto_step_ms(casted);
    Ok(())

}

fn set_last_auto_step_ms_default(g: &crate::PuzzleState) {
    g.set_last_auto_step_ms(i32::try_from(-1i64).unwrap_or_default());
}

fn set_last_second_tick_ms_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("last_second_tick_ms")) {
        return set_last_second_tick_ms_from_value(g, "/screen/vm/last_second_tick_ms", value);
    }

    set_last_second_tick_ms_default(g);
    Ok(())
}

fn set_last_second_tick_ms_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_last_second_tick_ms(casted);
    Ok(())

}

fn set_last_second_tick_ms_default(g: &crate::PuzzleState) {
    g.set_last_second_tick_ms(i32::try_from(0i64).unwrap_or_default());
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

fn set_recent_games_data_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("recent_games_data")) {
        return set_recent_games_data_from_value(g, "/screen/vm/recent_games_data", value);
    }

    set_recent_games_data_default(g);
    Ok(())
}

fn set_recent_games_data_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_string_list(value, path)?;
    let model = slint::VecModel::from(
    parsed
        .into_iter()
        .map(slint::SharedString::from)
        .collect::<Vec<slint::SharedString>>(),
);

    g.set_recent_games_data(slint::ModelRc::new(model));
    Ok(())

}

fn set_recent_games_data_default(g: &crate::PuzzleState) {
    g.set_recent_games_data(slint::ModelRc::new(slint::VecModel::from(vec![])));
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

fn set_solver_ctx_last_from_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("solver_ctx_last_from")) {
        return set_solver_ctx_last_from_from_value(g, "/screen/vm/solver_ctx_last_from", value);
    }

    set_solver_ctx_last_from_default(g);
    Ok(())
}

fn set_solver_ctx_last_from_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_solver_ctx_last_from(casted);
    Ok(())

}

fn set_solver_ctx_last_from_default(g: &crate::PuzzleState) {
    g.set_solver_ctx_last_from(i32::try_from(-1i64).unwrap_or_default());
}

fn set_solver_ctx_last_to_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("solver_ctx_last_to")) {
        return set_solver_ctx_last_to_from_value(g, "/screen/vm/solver_ctx_last_to", value);
    }

    set_solver_ctx_last_to_default(g);
    Ok(())
}

fn set_solver_ctx_last_to_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_solver_ctx_last_to(casted);
    Ok(())

}

fn set_solver_ctx_last_to_default(g: &crate::PuzzleState) {
    g.set_solver_ctx_last_to(i32::try_from(-1i64).unwrap_or_default());
}

fn set_solver_ctx_steps_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("solver_ctx_steps")) {
        return set_solver_ctx_steps_from_value(g, "/screen/vm/solver_ctx_steps", value);
    }

    set_solver_ctx_steps_default(g);
    Ok(())
}

fn set_solver_ctx_steps_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_solver_ctx_steps(casted);
    Ok(())

}

fn set_solver_ctx_steps_default(g: &crate::PuzzleState) {
    g.set_solver_ctx_steps(i32::try_from(0i64).unwrap_or_default());
}

fn set_solver_mode_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("solver_mode")) {
        return set_solver_mode_from_value(g, "/screen/vm/solver_mode", value);
    }

    set_solver_mode_default(g);
    Ok(())
}

fn set_solver_mode_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_string(value, path)?;
    g.set_solver_mode(parsed.into());
    Ok(())

}

fn set_solver_mode_default(g: &crate::PuzzleState) {
    g.set_solver_mode("auto".into());
}

fn set_solver_status_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("solver_status")) {
        return set_solver_status_from_value(g, "/screen/vm/solver_status", value);
    }

    set_solver_status_default(g);
    Ok(())
}

fn set_solver_status_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_string(value, path)?;
    g.set_solver_status(parsed.into());
    Ok(())

}

fn set_solver_status_default(g: &crate::PuzzleState) {
    g.set_solver_status("Solver: idle".into());
}

fn set_solver_task_pending_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("solver_task_pending")) {
        return set_solver_task_pending_from_value(g, "/screen/vm/solver_task_pending", value);
    }

    set_solver_task_pending_default(g);
    Ok(())
}

fn set_solver_task_pending_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_bool(value, path)?;
    g.set_solver_task_pending(parsed);
    Ok(())

}

fn set_solver_task_pending_default(g: &crate::PuzzleState) {
    g.set_solver_task_pending(false);
}

fn set_solver_task_token_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("solver_task_token")) {
        return set_solver_task_token_from_value(g, "/screen/vm/solver_task_token", value);
    }

    set_solver_task_token_default(g);
    Ok(())
}

fn set_solver_task_token_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_solver_task_token(casted);
    Ok(())

}

fn set_solver_task_token_default(g: &crate::PuzzleState) {
    g.set_solver_task_token(i32::try_from(0i64).unwrap_or_default());
}

fn set_status_text_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("status_text")) {
        return set_status_text_from_value(g, "/screen/vm/status_text", value);
    }

    set_status_text_default(g);
    Ok(())
}

fn set_status_text_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_string(value, path)?;
    g.set_status_text(parsed.into());
    Ok(())

}

fn set_status_text_default(g: &crate::PuzzleState) {
    g.set_status_text("Tap Shuffle to begin".into());
}

fn set_step_ms_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("step_ms")) {
        return set_step_ms_from_value(g, "/screen/vm/step_ms", value);
    }

    set_step_ms_default(g);
    Ok(())
}

fn set_step_ms_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_step_ms(casted);
    Ok(())

}

fn set_step_ms_default(g: &crate::PuzzleState) {
    g.set_step_ms(i32::try_from(100i64).unwrap_or_default());
}

fn set_tiles_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("tiles")) {
        return set_tiles_from_value(g, "/screen/vm/tiles", value);
    }

    set_tiles_default(g);
    Ok(())
}

fn set_tiles_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer_list(value, path)?;
    let values = parsed
    .into_iter()
    .map(|entry| {
        i32::try_from(entry)
            .map_err(|_| format!("value out of range for Slint int at path {path}: {entry}"))
    })
    .collect::<Result<Vec<i32>, String>>()?;
let model = slint::VecModel::from(values);

    g.set_tiles(slint::ModelRc::new(model));
    Ok(())

}

fn set_tiles_default(g: &crate::PuzzleState) {
    g.set_tiles(slint::ModelRc::new(slint::VecModel::from(vec![i32::try_from(1i64).unwrap_or_default(), i32::try_from(2i64).unwrap_or_default(), i32::try_from(3i64).unwrap_or_default(), i32::try_from(4i64).unwrap_or_default(), i32::try_from(5i64).unwrap_or_default(), i32::try_from(6i64).unwrap_or_default(), i32::try_from(7i64).unwrap_or_default(), i32::try_from(8i64).unwrap_or_default(), i32::try_from(9i64).unwrap_or_default(), i32::try_from(10i64).unwrap_or_default(), i32::try_from(11i64).unwrap_or_default(), i32::try_from(12i64).unwrap_or_default(), i32::try_from(13i64).unwrap_or_default(), i32::try_from(14i64).unwrap_or_default(), i32::try_from(15i64).unwrap_or_default(), i32::try_from(0i64).unwrap_or_default()])));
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

fn set_floating_tile_border_radius_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("border_radius")) {
        return set_floating_tile_border_radius_from_value(g, "/screen/vm/floating_tile/border_radius", value);
    }

    set_floating_tile_border_radius_default(g);
    Ok(())
}

fn set_floating_tile_border_radius_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_floating_tile_border_radius(casted);
    Ok(())

}

fn set_floating_tile_border_radius_default(g: &crate::PuzzleState) {
    g.set_floating_tile_border_radius(i32::try_from(6i64).unwrap_or_default());
}

fn set_floating_tile_border_width_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("border_width")) {
        return set_floating_tile_border_width_from_value(g, "/screen/vm/floating_tile/border_width", value);
    }

    set_floating_tile_border_width_default(g);
    Ok(())
}

fn set_floating_tile_border_width_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_floating_tile_border_width(casted);
    Ok(())

}

fn set_floating_tile_border_width_default(g: &crate::PuzzleState) {
    g.set_floating_tile_border_width(i32::try_from(1i64).unwrap_or_default());
}

fn set_floating_tile_font_size_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("font_size")) {
        return set_floating_tile_font_size_from_value(g, "/screen/vm/floating_tile/font_size", value);
    }

    set_floating_tile_font_size_default(g);
    Ok(())
}

fn set_floating_tile_font_size_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_floating_tile_font_size(casted);
    Ok(())

}

fn set_floating_tile_font_size_default(g: &crate::PuzzleState) {
    g.set_floating_tile_font_size(i32::try_from(16i64).unwrap_or_default());
}

fn set_floating_tile_font_weight_from_component(
    g: &crate::PuzzleState,
    component_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = component_vm.and_then(|root| root.get("font_weight")) {
        return set_floating_tile_font_weight_from_value(g, "/screen/vm/floating_tile/font_weight", value);
    }

    set_floating_tile_font_weight_default(g);
    Ok(())
}

fn set_floating_tile_font_weight_from_value(g: &crate::PuzzleState, path: &str, value: &Value) -> Result<(), String> {
    let parsed = parse_integer(value, path)?;
    let casted = i32::try_from(parsed)
        .map_err(|_| format!("value out of range for Slint int at path {path}: {parsed}"))?;
    g.set_floating_tile_font_weight(casted);
    Ok(())

}

fn set_floating_tile_font_weight_default(g: &crate::PuzzleState) {
    g.set_floating_tile_font_weight(i32::try_from(700i64).unwrap_or_default());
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

fn set_tile_table_ids_from_parsed(
    g: &crate::PuzzleState,
    parsed: &IdTableParsed,
    path: &str,
) -> Result<(), String> {
    let _ = path;
let values = parsed.ids.clone();

    let model = slint::VecModel::from(
    values
        .into_iter()
        .map(slint::SharedString::from)
        .collect::<Vec<slint::SharedString>>(),
);

    g.set_tile_table_ids(slint::ModelRc::new(model));
    Ok(())
}

fn set_tile_table_ids_default(g: &crate::PuzzleState) {
    g.set_tile_table_ids(slint::ModelRc::new(slint::VecModel::from(vec![])));
}

fn set_tile_table_label_from_parsed(
    g: &crate::PuzzleState,
    parsed: &IdTableParsed,
    path: &str,
) -> Result<(), String> {
    let raw_values = parsed
        .columns
        .get("label")
        .cloned()
        .ok_or_else(|| format!("missing id_table column 'label'"))?;
if raw_values.len() != parsed.ids.len() {
    return Err(format!(
        "inconsistent id_table column 'label' length: expected {}, got {}",
        parsed.ids.len(),
        raw_values.len()
    ));
}
let values = parse_string_list(&Value::Array(raw_values), &format!("{path}/label"))?;

    let model = slint::VecModel::from(
    values
        .into_iter()
        .map(slint::SharedString::from)
        .collect::<Vec<slint::SharedString>>(),
);

    g.set_tile_table_label(slint::ModelRc::new(model));
    Ok(())
}

fn set_tile_table_label_default(g: &crate::PuzzleState) {
    g.set_tile_table_label(slint::ModelRc::new(slint::VecModel::from(vec![])));
}

fn set_tile_table_pos_from_parsed(
    g: &crate::PuzzleState,
    parsed: &IdTableParsed,
    path: &str,
) -> Result<(), String> {
    let raw_values = parsed
        .columns
        .get("pos")
        .cloned()
        .ok_or_else(|| format!("missing id_table column 'pos'"))?;
if raw_values.len() != parsed.ids.len() {
    return Err(format!(
        "inconsistent id_table column 'pos' length: expected {}, got {}",
        parsed.ids.len(),
        raw_values.len()
    ));
}
let values = parse_integer_list(&Value::Array(raw_values), &format!("{path}/pos"))?;

    let values = values
    .into_iter()
    .map(|entry| {
        i32::try_from(entry)
            .map_err(|_| format!("value out of range for Slint int at path {path}: {entry}"))
    })
    .collect::<Result<Vec<i32>, String>>()?;
let model = slint::VecModel::from(values);

    g.set_tile_table_pos(slint::ModelRc::new(model));
    Ok(())
}

fn set_tile_table_pos_default(g: &crate::PuzzleState) {
    g.set_tile_table_pos(slint::ModelRc::new(slint::VecModel::from(vec![])));
}

fn set_tile_table_crop_x_from_parsed(
    g: &crate::PuzzleState,
    parsed: &IdTableParsed,
    path: &str,
) -> Result<(), String> {
    let raw_values = parsed
        .columns
        .get("crop_x")
        .cloned()
        .ok_or_else(|| format!("missing id_table column 'crop_x'"))?;
if raw_values.len() != parsed.ids.len() {
    return Err(format!(
        "inconsistent id_table column 'crop_x' length: expected {}, got {}",
        parsed.ids.len(),
        raw_values.len()
    ));
}
let values = parse_integer_list(&Value::Array(raw_values), &format!("{path}/crop_x"))?;

    let values = values
    .into_iter()
    .map(|entry| {
        i32::try_from(entry)
            .map_err(|_| format!("value out of range for Slint int at path {path}: {entry}"))
    })
    .collect::<Result<Vec<i32>, String>>()?;
let model = slint::VecModel::from(values);

    g.set_tile_table_crop_x(slint::ModelRc::new(model));
    Ok(())
}

fn set_tile_table_crop_x_default(g: &crate::PuzzleState) {
    g.set_tile_table_crop_x(slint::ModelRc::new(slint::VecModel::from(vec![])));
}

fn set_tile_table_crop_y_from_parsed(
    g: &crate::PuzzleState,
    parsed: &IdTableParsed,
    path: &str,
) -> Result<(), String> {
    let raw_values = parsed
        .columns
        .get("crop_y")
        .cloned()
        .ok_or_else(|| format!("missing id_table column 'crop_y'"))?;
if raw_values.len() != parsed.ids.len() {
    return Err(format!(
        "inconsistent id_table column 'crop_y' length: expected {}, got {}",
        parsed.ids.len(),
        raw_values.len()
    ));
}
let values = parse_integer_list(&Value::Array(raw_values), &format!("{path}/crop_y"))?;

    let values = values
    .into_iter()
    .map(|entry| {
        i32::try_from(entry)
            .map_err(|_| format!("value out of range for Slint int at path {path}: {entry}"))
    })
    .collect::<Result<Vec<i32>, String>>()?;
let model = slint::VecModel::from(values);

    g.set_tile_table_crop_y(slint::ModelRc::new(model));
    Ok(())
}

fn set_tile_table_crop_y_default(g: &crate::PuzzleState) {
    g.set_tile_table_crop_y(slint::ModelRc::new(slint::VecModel::from(vec![])));
}

fn apply_id_table_tile_table_from_vm(
    g: &crate::PuzzleState,
    screen_vm: Option<&serde_json::Map<String, Value>>,
) -> Result<(), String> {
    if let Some(value) = screen_vm.and_then(|root| root.get("tile_table")) {
        return apply_id_table_tile_table_from_value(g, value, "/screen/vm/tile_table");
    }

    set_tile_table_ids_default(g);
    set_tile_table_label_default(g);
    set_tile_table_pos_default(g);
    set_tile_table_crop_x_default(g);
    set_tile_table_crop_y_default(g);
    Ok(())
}

fn apply_id_table_tile_table_from_value(
    g: &crate::PuzzleState,
    value: &Value,
    path: &str,
) -> Result<(), String> {
    let parsed = parse_id_table(value, path)?;
    set_tile_table_ids_from_parsed(g, &parsed, path)?;
    set_tile_table_label_from_parsed(g, &parsed, path)?;
    set_tile_table_pos_from_parsed(g, &parsed, path)?;
    set_tile_table_crop_x_from_parsed(g, &parsed, path)?;
    set_tile_table_crop_y_from_parsed(g, &parsed, path)?;
    Ok(())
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

struct IdTableParsed {
    ids: Vec<String>,
    columns: std::collections::BTreeMap<String, Vec<Value>>,
}

fn parse_id_table(value: &Value, path: &str) -> Result<IdTableParsed, String> {
    let object = value
        .as_object()
        .ok_or_else(|| format!("expected id_table object at path {path}"))?;

    let order = object
        .get("order")
        .and_then(Value::as_array)
        .ok_or_else(|| format!("missing id_table order at path {path}"))?;

    let by_id = object
        .get("by_id")
        .and_then(Value::as_object)
        .ok_or_else(|| format!("missing id_table by_id at path {path}"))?;

    let mut ids = Vec::with_capacity(order.len());
    let mut columns: std::collections::BTreeMap<String, Vec<Value>> =
        std::collections::BTreeMap::new();

    for (index, id_value) in order.iter().enumerate() {
        let id = id_value
            .as_str()
            .ok_or_else(|| format!("expected id string at path {path}/order/{index}"))?
            .to_owned();

        let row = by_id
            .get(&id)
            .and_then(Value::as_object)
            .ok_or_else(|| format!("missing id_table row for id '{id}' at path {path}"))?;

        ids.push(id);

        for (column, column_value) in row {
            columns
                .entry(column.clone())
                .or_insert_with(Vec::new)
                .push(column_value.clone());
        }
    }

    Ok(IdTableParsed { ids, columns })
}

