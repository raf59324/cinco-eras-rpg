# Cada diez tics, las del resto del mundo. «Congelado» baja de diez en diez para durar lo mismo.
scoreboard players set $hollin in.dummy 0
execute as @e[type=#incendium:mobs_no_player,tag=!in.checked] at @s run function incendium:entity/mob/init
execute as @e[type=#incendium:mobs_no_player] unless score @s in.eid matches 0..32767 run function incendium:technical/entity_id/check
execute in minecraft:overworld run function hollin:incendium/fuera
execute in minecraft:the_end run function hollin:incendium/fuera
