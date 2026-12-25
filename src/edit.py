"""Apply only original mod edits to the pinned CLI's local GML dump."""
from pathlib import Path

source = Path("src/CodeEntries")
out = Path("edits")
out.mkdir()


def edit(event, changes):
    name = f"gml_Object_obj_{event}.gml"
    lines = (source / name).read_text(encoding="utf-8").splitlines(keepends=True)
    # One-based original line numbers, applied backwards to keep offsets stable.
    for number, old, new in sorted(changes, reverse=True):
        if old is None:
            lines.insert(number - 1, new + "\n")
        else:
            if lines[number - 1].count(old) != 1:
                raise ValueError(f"Unexpected input at {name}:{number}")
            lines[number - 1] = lines[number - 1].replace(old, new, 1)
    (out / name).write_text("".join(lines), encoding="utf-8")


edit("controller_char_creation_class_Create_0", [
    (22, "lang(", 'arg0 == "class_depraved" ? "Depraved" : lang('),
    (43, "if (", 'status.attribute_points = 0;\n                if (class_key != "class_depraved" && '),
    # Skip the entire equipment and bonus item block, including random rolls.
    (71, None, '                if (class_key != "class_depraved") {'),
    (132, None, "                }"),
    (140, "lang(", 'class_key == "class_depraved" ? "No gear. No supplies. Only your fists." : lang('),
    (184, ", true);", ');\ncreate_class_button("class_depraved", {}, -1, -1, -1, [], true);'),
    (193, None, """        if (obj_ui_element_character_display.char_armor == undefined)
        {
            obj_controller_session.session_data.player.equipment.body = undefined;
        }
        else {"""),
    (200, None, "        }"),
    # The player constructor needs an attack before the normal equip fallback.
    (206, 'add_inventory_item(create_weapon("fist_basic"), false);', """var basic_fist = create_weapon("fist_basic");
        if (obj_controller_session.session_data.player.equipment.weapon == undefined)
        {
            basic_fist.equipped = true;
            obj_controller_session.session_data.player.equipment.weapon = basic_fist;
        }
        add_inventory_item(basic_fist, false);"""),
])

edit("ui_element_character_display_Draw_64", [
    (18, "if (", "if (char_armor != undefined && "),
])

# Repair v1's empty weapon slot in memory without creating a second fist.
edit("controller_game_Other_4", [
    (3, None, """    if (obj_controller_session.session_data.player.equipment.weapon == undefined && array_length(obj_controller_session.session_data.inventory.weapons) == 1)
    {
        var basic_fist = obj_controller_session.session_data.inventory.weapons[0];
        if (basic_fist.key == "fist_basic")
        {
            basic_fist.equipped = true;
            obj_controller_session.session_data.player.equipment.weapon = basic_fist;
        }
    }"""),
])
