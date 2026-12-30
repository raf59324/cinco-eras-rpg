# Cinco Eras: el reloj de Incendium recorría todas las criaturas de todas las dimensiones nueve veces en cada tic. Con ciudades llenas eran 3 ms de cada 50.
# Lo suyo pasa en el Nether: allí sigue igual, y solo si hay alguien. Lo de los jugadores y los proyectiles, igual en todas partes. Lo demás, cada medio segundo.
schedule function incendium:clocks/main 1t replace
function incendium:technical/main
execute as @a at @s run function incendium:player/main
function incendium:castle/main
execute in minecraft:the_nether if entity @a[distance=0..] run function hollin:incendium/nether
scoreboard players add $hollin in.dummy 1
execute if score $hollin in.dummy matches 10.. run function hollin:incendium/despacio
# Flechas, objetos y soportes: los nuevos se miran un tic sí y otro no, y los especiales en cada tic, pero solo si hay alguno.
scoreboard players add $hollin_par in.dummy 1
execute if score $hollin_par in.dummy matches 2.. run function hollin:incendium/nuevos
execute if score $hollin_hay in.dummy matches 1 as @e[type=#incendium:other,tag=in.ticking_entity] at @s run function incendium:entity/other/main
execute if entity @a[tag=nbs_borderofli] run function incendium:border_of_life/tick
execute as @a[scores={in.cd_shield=1..},predicate=incendium:holding/radiation_shield] run effect clear @s poison
execute as @a[scores={in.cd_shield=1..},predicate=incendium:holding/necrotic_shield] run effect clear @s wither
