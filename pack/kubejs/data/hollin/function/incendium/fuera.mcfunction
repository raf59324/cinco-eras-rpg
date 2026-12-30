execute as @e[distance=0..,type=#incendium:mobs_no_player,tag=in.ticking_entity] at @s run function incendium:entity/mob/main
scoreboard players set @e[distance=0..,type=#incendium:mobs,scores={in.frozen=1..10}] in.frozen 0
scoreboard players remove @e[distance=0..,type=#incendium:mobs,scores={in.frozen=11..}] in.frozen 10
execute at @e[distance=0..,type=#incendium:mobs,scores={in.frozen=1..}] run particle minecraft:snowflake ~ ~1.6 ~ 0.1 0.05 0.1 .1 5 force
