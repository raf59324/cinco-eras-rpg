scoreboard players set $hollin_par in.dummy 0
execute as @e[type=#incendium:other,tag=!in.checked] at @s run function incendium:entity/other/init
execute store success score $hollin_hay in.dummy if entity @e[type=#incendium:other,tag=in.ticking_entity,limit=1]
