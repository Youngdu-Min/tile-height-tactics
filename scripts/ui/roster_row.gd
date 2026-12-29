class_name RosterRow
extends Button
## 아군 한 명: 초상화, 이번 턴에 남은 이동·무기, 체력

const USED: Color = Color(1.0, 1.0, 1.0, 0.2)
const DONE: Color = Color(0.5, 0.5, 0.55)
const DEAD: Color = Color(0.22, 0.2, 0.22)


func setup(unit: BattleUnit) -> void:
	tooltip_text = unit.display_name
	%Weapon.texture = Icons.TEXTURES[WeaponRules.OF[unit.type][0]]
	%Stage.add_child(UnitView.create_portrait(unit.type))
	%Portrait.texture = %Stage.get_texture()


func update_state(state: BattleState, unit: BattleUnit, is_selected: bool) -> void:
	var can_move: bool = Movement.can_move(state, unit)
	var can_attack: bool = WeaponRules.can_use(state, unit)
	set_pressed_no_signal(is_selected)
	disabled = unit.is_dead
	%Move.modulate = Color.WHITE if can_move else USED
	%Weapon.modulate = Color.WHITE if can_attack else USED
	%Hp.set_counts(0 if unit.is_dead else unit.hp, unit.max_hp)
	%Portrait.modulate = DEAD if unit.is_dead else (Color.WHITE if can_move or can_attack else DONE)
