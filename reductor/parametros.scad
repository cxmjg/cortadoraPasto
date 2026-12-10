// Reductor planetario para el piñón del motor.
// Editá este archivo: el resto de las piezas leen estas medidas.
// Unidades: milímetros y grados.

/* [Piñón del motor] */
dientes_sol = 12;
diametro_exterior_sol = 9;
// Desde la carcasa del motor hasta el extremo del piñón. Los dientes empiezan más adentro.
altura_pinon = 16;
// 0 usa el módulo que sale del diámetro y los dientes.
// Si medís mejor el paso, poné módulo = paso_circular / PI.
forzar_modulo = 0;
angulo_presion = 20;
holgura_diente = 0.12;

/* [Tren] */
// Con 12 dientes de sol y 3 planetas, este número tiene que ser múltiplo de 3.
// 27, 30 y 36 arman bien. 30 da una reducción de 7 a 1.
dientes_planeta = 30;
cantidad_planetas = 3;
// 90° aleja los pasadores de los tornillos del motor.
angulo_planetas = 90;
// Giro extra si en el corte del ensamble un diente pisa al vecino.
ajuste_fase_planeta = 0;
ajuste_fase_corona = 0;

/* [Motor] */
diametro_motor = 38;
separacion_agujeros_motor = 25;
diametro_agujero_motor = 3;
diametro_paso_tornillo_motor = 3.3;
entre_caras_tuerca_m3 = 5.5;
holgura_tuerca_m3 = 0.35;
profundidad_cajera_tuerca_motor = 2.7;
espesor_base = 5.5;
// El eje del motor recorre este hueco antes de llegar al engranaje.
diametro_hueco_motor = 13;
distancia_engranaje_motor = 9;
diametro_eje_motor = 4.5;
holgura_eje_motor = 0.2;
// El cubo ocupa el tramo sin dientes y tiene que pasar por el hueco de 13 mm.
diametro_cubo_pinon = 11;
// Agujero para un prisionero M3 que muerda el plástico.
diametro_prisionero_pinon = 2.6;
// Aire entre el fondo del hueco y la cara de los planetas.
holgura_frente_pinon = 0.35;
pared_manguito_motor = 1.8;

/* [Eje de salida y pieza del usuario] */
diametro_hueco_pieza = 25;
holgura_eje_pieza = 0.4;
largo_tornillo = 25;
// Largo liso del tornillo, antes de la rosca. La cuchilla ocupa 7 mm y la arandela el milímetro que queda.
espesor_pieza_giratoria = 8;
espesor_pieza_montada = 7;
diametro_visual_pieza = 60;
diametro_hombro = 32;
saliente_hombro = 10;
ancho_llave_hombro = 27;
paso_rosca = 2.0;
// 1 derecha, -1 izquierda.
sentido_rosca = 1;
// Ángulo del flanco respecto del plano horizontal, con el tornillo parado.
// 30 es la métrica de 60°: el filete queda muy acostado y pide soporte.
// 50 deja el flanco más parado que 45°, así se imprime en vertical sin soportes.
angulo_flanco_rosca = 50;
// Holgura de impresión de la rosca. 0.4 entra justo, 0.5 es cómodo en FDM.
holgura_rosca = 0.5;
espesor_tuerca = 8;
ancho_tuerca = 38;
largo_piloto = 2;
agujero_traba = true;
diametro_traba = 2;

/* [Eje de los planetas: tornillo M3 x 18 avellanado] */
// El largo de un avellanado incluye la cabeza. La cabeza queda al ras del aro, del lado del motor.
diametro_tornillo_planeta = 3;
largo_tornillo_planeta = 18;
diametro_cabeza_tornillo_planeta = 6.4;
altura_cabeza_tornillo_planeta = 1.7;
// El planeta gira sobre el tornillo. El disco se rosca al apretar.
holgura_giro_planeta = 0.3;
diametro_paso_aro = 3.2;
diametro_rosca_disco = 2.6;
espesor_aro = 2.6;
// Aire entre la base y la cabeza, para que un tornillo apenas salido no roce.
holgura_aro = 0.8;
pared_pasador = 3.2;

/* [Cuerpo y tapa] */
espesor_pared = 9;
// El disco es más alto que el engranaje para que la punta del M3x18 quede adentro y no toque la tapa.
espesor_disco = 8.9;
espesor_tapa = 6;
altura_faldon = 3.5;
espesor_faldon = 2.4;
holgura_faldon = 0.8;
holgura_axial = 0.45;
juego_axial_disco = 0.7;
holgura_disco = 0.8;
holgura_giro = 0.6;
filete_eje = 0.6;
diametro_tornillo_tapa = 3.2;
cantidad_tornillos_tapa = 6;
angulo_tornillos_tapa = 15;
diametro_asiento_tornillo = 6.8;
profundidad_asiento_tornillo = 0.4;

// ---------------------------------------------------------------------------
// Medidas que salen solas de las de arriba.
// ---------------------------------------------------------------------------

function modulo() =
    forzar_modulo > 0 ? forzar_modulo : diametro_exterior_sol / (dientes_sol + 2);

function dientes_corona() = dientes_sol + 2 * dientes_planeta;
function relacion() = 1 + dientes_corona() / dientes_sol;
function radio_primitivo(dientes) = modulo() * dientes / 2;
function distancia_ejes() = radio_primitivo(dientes_sol) + radio_primitivo(dientes_planeta);

function radio_cabeza_externo(dientes) = modulo() * (dientes + 2) / 2;
function radio_pie_externo(dientes) = modulo() * (dientes / 2 - 1.25);
function radio_punta_corona() = modulo() * (dientes_corona() - 2) / 2;
function radio_pie_corona() = radio_primitivo(dientes_corona()) + 1.25 * modulo();

function diametro_exterior_engranaje(dientes) = modulo() * (dientes + 2);
function diametro_agujero_pinon() = diametro_hueco_motor;
function diametro_manguito_motor() = diametro_hueco_motor + 2 * pared_manguito_motor;
function diametro_agujero_planeta() = diametro_tornillo_planeta + holgura_giro_planeta;
function diametro_vastago() = diametro_hueco_pieza - holgura_eje_pieza;
function espesor_arandela() = espesor_pieza_giratoria - espesor_pieza_montada;
function diametro_agujero_arandela() = diametro_vastago() + holgura_eje_pieza;
function diametro_arandela() = diametro_hombro;
function largo_rosca() = largo_tornillo - espesor_pieza_giratoria - largo_piloto;
// threads.scad suma 0.25*holgura al diámetro. Se descuenta para que la cresta
// no supere el tramo liso ni el hueco de 25 mm de la pieza.
function diametro_nominal_rosca() = diametro_vastago() - 0.25 * holgura_rosca;
// Fondo del tornillo: el mismo triángulo que arma threads.scad con angulo_flanco_rosca.
function diametro_fondo_rosca() = diametro_nominal_rosca() - paso_rosca / tan(angulo_flanco_rosca);
// Cresta interna de la tuerca. Tiene que quedar bajo el tramo liso para que la tuerca haga tope.
function diametro_menor_tuerca() =
    1.01 * diametro_nominal_rosca() + 1.25 * holgura_rosca - paso_rosca / tan(angulo_flanco_rosca);
function diametro_cojinete() = diametro_hombro + holgura_giro;

function z_inicio_aro() = espesor_base + holgura_aro;
function z_fin_aro() = z_inicio_aro() + espesor_aro;
// Los dientes del motor empiezan al fondo del hueco, con un pelo de aire.
function z_inicio_engrane() = distancia_engranaje_motor + holgura_frente_pinon;
function altura_engrane_util() = altura_pinon - z_inicio_engrane();
function z_fin_engrane() = z_inicio_engrane() + altura_engrane_util();
function z_inicio_disco() = z_fin_engrane() + holgura_axial;
function z_fin_disco() = z_inicio_disco() + espesor_disco;
function z_cara_interna_tapa() = z_fin_disco() + juego_axial_disco;
function z_cara_externa_tapa() = z_cara_interna_tapa() + espesor_tapa;
function z_fin_hombro() = z_cara_externa_tapa() + saliente_hombro;
function altura_cuerpo() = z_cara_interna_tapa() - espesor_base;

// Cabeza al ras de la cara del aro que mira al motor. La punta entra en el disco.
function z_cabeza_tornillo_planeta() = z_inicio_aro();
function z_punta_tornillo_planeta() = z_cabeza_tornillo_planeta() + largo_tornillo_planeta;
function profundidad_tornillo_en_disco() = z_punta_tornillo_planeta() - z_inicio_disco();
function z_traba() = espesor_pieza_giratoria + espesor_tuerca + 1.5;

function radio_disco() =
    max(
        distancia_ejes() + diametro_tornillo_planeta / 2 + pared_pasador,
        diametro_hombro / 2 + 2.2
    );
function diametro_disco() = 2 * radio_disco();
function radio_alojamiento_disco() = radio_disco() + holgura_disco / 2;
function diametro_alojamiento_disco() = 2 * radio_alojamiento_disco();

// El aro tiene que tapar la cabeza avellanada, no solo el vastago de 3 mm.
function radio_aro_exterior() = distancia_ejes() + diametro_cabeza_tornillo_planeta / 2 + 1.3;
function radio_aro_interior() =
    max(
        diametro_manguito_motor() / 2 + 0.7,
        distancia_ejes() - diametro_cabeza_tornillo_planeta / 2 - 1.3
    );

function radio_barrido_planeta() = distancia_ejes() + radio_cabeza_externo(dientes_planeta);
function radio_camara_trasera() = radio_barrido_planeta() + 0.8;
function diametro_camara_trasera() = 2 * radio_camara_trasera();

function radio_exterior_cuerpo() = radio_pie_corona() + espesor_pared;
function diametro_exterior_cuerpo() = 2 * radio_exterior_cuerpo();
function diametro_faldon_interior() = diametro_exterior_cuerpo() + holgura_faldon;
function diametro_faldon_exterior() = diametro_faldon_interior() + 2 * espesor_faldon;

function radio_min_tornillos() =
    max(radio_alojamiento_disco(), radio_camara_trasera(), radio_pie_corona())
    + diametro_tornillo_tapa / 2 + 1.5;
function radio_max_tornillos() =
    radio_exterior_cuerpo() - diametro_tornillo_tapa / 2 - 1.5;
function radio_tornillos_tapa() = (radio_min_tornillos() + radio_max_tornillos()) / 2;

function angulo_planeta(indice) = angulo_planetas + indice * 360 / cantidad_planetas;
function angulo_tornillo_tapa(indice) = angulo_tornillos_tapa + indice * 360 / cantidad_tornillos_tapa;
function fase_planeta() = 180 / dientes_planeta + ajuste_fase_planeta;
function fase_corona() =
    (dientes_planeta % 2 == 0 ? 0 : 180 / dientes_corona()) + ajuste_fase_corona;
// Giro del planeta respecto del brazo que lo lleva.
function giro_planeta(angulo_orbita) =
    -angulo_orbita * dientes_sol / dientes_planeta + fase_planeta();

function cuerda(radio, dientes) = 2 * radio * sin(180 / dientes);
function largo_stack_carcasa() = espesor_tapa + altura_cuerpo() + espesor_base;
function largo_m3_sugerido() = ceil((largo_stack_carcasa() + 4) / 5) * 5;
function mm(valor) = round(valor * 100) / 100;

module verificar() {
    assert(dientes_sol >= 6, "El piñón necesita al menos 6 dientes.");
    assert(cantidad_planetas >= 2, "Hacen falta al menos 2 planetas.");
    assert((dientes_sol + dientes_corona()) % cantidad_planetas == 0,
        "Los planetas no cierran. Con 12 dientes de sol y 3 planetas, dientes_planeta tiene que ser múltiplo de 3.");
    assert(altura_engrane_util() >= 5,
        "El piñón no entra lo suficiente en la caja. Revisá altura_pinon y distancia_engranaje_motor.");
    assert(z_fin_aro() + 0.2 < z_inicio_engrane(),
        "El aro invade la zona de los dientes.");
    assert(distancia_engranaje_motor > espesor_base + 1,
        "El hueco del motor tiene que sobresalir de la base para llegar al engranaje.");
    assert(diametro_cubo_pinon + 0.8 < diametro_hueco_motor,
        "El cubo del piñón no entra en el hueco de la base.");
    assert(radio_pie_externo(dientes_sol) - (diametro_eje_motor + holgura_eje_motor) / 2 >= 0.45,
        "El eje del motor se come el fondo del diente. El piñón de 9 mm queda con poca pared.");
    assert(diametro_manguito_motor() / 2 + 0.5 < radio_aro_interior(),
        "El manguito del hueco no entra en el aro de los pasadores.");
    assert(diametro_manguito_motor() / 2 + 0.4 < distancia_ejes() - diametro_tornillo_planeta / 2,
        "El manguito del hueco choca con los tornillos de los planetas.");
    assert(diametro_agujero_planeta() + 3 < 2 * radio_pie_externo(dientes_planeta),
        "El agujero del planeta se come el diente.");
    assert(2 * distancia_ejes() * sin(180 / cantidad_planetas) > 2 * radio_cabeza_externo(dientes_planeta) + 0.6,
        "Los planetas chocan entre sí.");
    assert(radio_disco() + 0.35 < radio_punta_corona(),
        "El disco no pasa por la corona. Subí dientes_planeta: 27, 30 o 36.");
    assert(radio_aro_exterior() + 0.35 < radio_punta_corona(),
        "El aro de los pasadores no entra en la corona.");
    assert(radio_aro_exterior() > distancia_ejes() + diametro_cabeza_tornillo_planeta / 2 + 1,
        "La cabeza del tornillo se sale por fuera del aro.");
    assert(radio_aro_interior() + 1 < distancia_ejes() - diametro_cabeza_tornillo_planeta / 2,
        "La cabeza del tornillo se come el aro por dentro.");
    assert(diametro_hombro > diametro_vastago() + 3,
        "El hombro tiene que ser más grande que el hueco de 25 mm para poder apretar la pieza.");
    assert(radio_disco() > diametro_hombro / 2 + 1.6,
        "La tapa no alcanza a trabar el disco.");
    assert(ancho_llave_hombro + 0.4 < diametro_hombro, "Los planos del hombro se comen el hombro.");
    assert(ancho_llave_hombro > diametro_vastago() + 1, "Los planos del hombro quedan debajo del tornillo.");
    assert(saliente_hombro >= 8, "El hombro que sale de la tapa es corto para poner la llave.");
    assert(espesor_pieza_montada > 0 && espesor_arandela() >= 1,
        "La pieza montada no entra en el tramo liso. Revisá espesor_pieza_montada.");
    assert(largo_rosca() >= espesor_tuerca + 2,
        "El tornillo de salida no cubre la pieza y la tuerca. Subí largo_tornillo o corregí espesor_pieza_giratoria.");
    assert(!agujero_traba || z_traba() - diametro_traba / 2 > espesor_pieza_giratoria + espesor_tuerca,
        "El agujero de traba cae donde apoya la tuerca.");
    assert(!agujero_traba || z_traba() + diametro_traba / 2 < largo_tornillo - largo_piloto,
        "El agujero de traba se sale del tornillo.");
    assert(filete_eje <= juego_axial_disco, "El filete del eje toca la tapa.");
    assert(radio_max_tornillos() > radio_min_tornillos() + 0.3,
        "La pared es fina para los tornillos de la carcasa. Subí espesor_pared.");
    assert(separacion_agujeros_motor / 2 - (entre_caras_tuerca_m3 + holgura_tuerca_m3) / (2 * cos(30))
        > diametro_agujero_pinon() / 2 + 1,
        "La tuerca M3 del motor choca con el agujero del piñón.");
    assert(diametro_motor / 2 + 1 < radio_tornillos_tapa() - diametro_tornillo_tapa / 2,
        "Los tornillos de la carcasa pisan el motor.");
    assert(angulo_flanco_rosca >= 40 && angulo_flanco_rosca <= 55,
        "angulo_flanco_rosca fuera de un filete imprimible. 50 se imprime sin soporte.");
    assert(holgura_rosca >= 0.15 && holgura_rosca <= 0.9,
        "holgura_rosca fuera de un ajuste imprimible. Usá entre 0.3 y 0.7.");
    assert(diametro_menor_tuerca() + 0.5 < diametro_vastago(),
        "La tuerca pasaría el tramo liso. Bajá holgura_rosca.");
    assert(z_cabeza_tornillo_planeta() > espesor_base + 0.4,
        "La cabeza del tornillo del planeta roza la base. Subí holgura_aro.");
    assert(z_punta_tornillo_planeta() < z_fin_disco() - 0.6,
        "El tornillo del planeta asoma del disco y toca la tapa.");
    assert(z_punta_tornillo_planeta() > z_inicio_disco() + 4,
        "El tornillo del planeta entra poco en el disco.");
    assert(altura_cabeza_tornillo_planeta + 0.4 < espesor_aro,
        "La cabeza avellanada no entra en el aro.");
    assert(radio_punta_corona() > 8, "La corona quedó demasiado chica.");
}

echo(str("Modulo: ", round(modulo() * 1000) / 1000, " mm"));
echo(str("Reduccion: ", mm(relacion()), " a 1 (corona fija, el portaplanetas gira con el motor)"));
echo(str("Dientes sol / planeta / corona: ", dientes_sol, " / ", dientes_planeta, " / ", dientes_corona()));
echo(str("Diametro exterior del cuerpo: ", mm(diametro_exterior_cuerpo()), " mm"));
echo(str("Alto de diente que engrana: ", mm(altura_engrane_util()), " mm"));
echo(str("Cuerda entre centros de diente en la PUNTA del pinon: ", mm(cuerda(diametro_exterior_sol / 2, dientes_sol)), " mm"));
echo(str("Cuerda en el diametro primitivo: ", mm(cuerda(radio_primitivo(dientes_sol), dientes_sol)), " mm"));
echo(str("Paso circular: ", mm(PI * modulo()), " mm"));
echo(str("Tornillos de carcasa: ", cantidad_tornillos_tapa, " x M3 x ", largo_m3_sugerido(),
    " mm (el paquete mide ", mm(largo_stack_carcasa()), " mm)"));
echo(str("Tornillo de salida: diametro ", mm(diametro_vastago()), " mm x ", largo_tornillo,
    " mm, paso ", paso_rosca, " mm, tuerca de ", ancho_tuerca, " mm entre caras"));
echo(str("Hueco del motor: diametro ", diametro_hueco_motor, " mm x ", distancia_engranaje_motor,
    " mm. Los dientes engranan ", mm(altura_engrane_util()), " mm a partir de ahi"));
echo(str("Eje de planeta: tornillo M", diametro_tornillo_planeta, " x ", largo_tornillo_planeta,
    " avellanado. No se imprime pasador."));

verificar();
