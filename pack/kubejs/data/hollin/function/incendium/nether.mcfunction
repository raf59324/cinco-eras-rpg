# En cada tic, solo las criaturas del Nether.
execute as @e[distance=0..,type=#incendium:mobs_no_player,tag=!in.checked] at @s run function incendium:entity/mob/init
execute as @e[distance=0..,type=#incendium:mobs_no_player,tag=in.ticking_entity] at @s run function incendium:entity/mob/main
scoreboard players remove @e[distance=0..,type=#incendium:mobs,scores={in.frozen=1..}] in.frozen 1
execute at @e[distance=0..,type=#incendium:mobs,scores={in.frozen=1..},predicate=incendium:random/10] run particle minecraft:snowflake ~ ~1.6 ~ 0.1 0.05 0.1 .1 5 force
