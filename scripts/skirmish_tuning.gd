@tool
class_name SkirmishTuning
extends Resource
## Shared combat and opening formation values for an encounter.

@export_range(1, 20) var attack_range := 3
@export_range(1, 99) var attack_damage := 1
@export_range(0, 99) var mark_bonus := 1
@export_range(0, 99) var reaction_bonus := 1
@export_range(0.0, 50.0, 0.01) var formation_spacing := 4.88
@export_range(0.0, 50.0, 0.01) var front_rank_offset := 4.95
@export_range(0.0, 50.0, 0.01) var back_rank_gap := 1.41
