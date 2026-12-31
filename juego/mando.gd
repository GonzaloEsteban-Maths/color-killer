class_name Mando
## Los numeros que dicen como obedece la tribu. Se ajustan todos aqui: ni el dano, ni la vida, ni la velocidad base estan.

## Cuantas velocidades maximas gana o pierde por segundo una tropa. Mas alto, arranca antes.
const ACELERACION := 12.0
## Lo que se puede fallar al pulsar un enemigo, en puntos de la pantalla.
const MARGEN_CLIC := 12.0
## Quien dispara a un enemigo elegido se acerca esto de mas, para no quedarse justo en el limite si el otro se mueve.
const MARGEN_TIRO := 6.0
## A cuanto del enemigo elegido se quedan los que curan.
const CURANDEROS := 70.0
## Si el sitio de una tropa cae donde no se puede estar, hasta donde se le busca otro.
const OTRO_SITIO := 120.0
## Segundos que se ve la confirmacion de una orden.
const CONFIRMA := 0.45
