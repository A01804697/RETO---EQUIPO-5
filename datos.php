<?php
// Devuelve en JSON lo que necesita el dashboard (base de datos WearableIoT)
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');
ob_start();
include 'conexion.php';     // imprime un mensaje en HTML: se oculta para no romper el JSON
include 'limites.php';
ob_end_clean();

function filas($pdo, $sql, $p = []) {
  try { $s = $pdo->prepare($sql); $s->execute($p); return $s->fetchAll(PDO::FETCH_ASSOC); }
  catch (Exception $e) { return []; }
}
function ultimo($pdo, $tabla) {
  $r = filas($pdo, "SELECT valor, fecha, hora FROM $tabla ORDER BY fecha DESC, hora DESC LIMIT 1");
  return $r ? ['valor' => (float)$r[0]['valor'], 'fecha' => $r[0]['fecha'], 'hora' => $r[0]['hora']] : null;
}
function resumen($pdo, $tabla) {
  $r = filas($pdo, "SELECT MIN(valor) mn, MAX(valor) mx, AVG(valor) pr, COUNT(*) n FROM $tabla WHERE fecha = CURDATE()");
  if (!$r || !$r[0]['n']) return null;
  return ['min' => (float)$r[0]['mn'], 'max' => (float)$r[0]['mx'], 'prom' => round((float)$r[0]['pr'], 1), 'n' => (int)$r[0]['n']];
}
function serie($pdo, $tabla, $n = 40) {
  $r = filas($pdo, "SELECT valor, hora FROM $tabla WHERE fecha = CURDATE() ORDER BY hora DESC LIMIT $n");
  return array_reverse(array_map(fn($x) => ['hora' => $x['hora'], 'valor' => (float)$x['valor']], $r));
}

$ahora    = filas($pdo, "SELECT NOW() ahora");
$paciente = filas($pdo, "SELECT p.nombre, p.apellido FROM Paciente p JOIN Dispositivo d ON d.idPaciente = p.idPaciente LIMIT 1");
$alertas  = filas($pdo, "SELECT tipo, gravedad, hora FROM Alerta WHERE fecha = CURDATE() ORDER BY hora DESC, idAlerta DESC");

echo json_encode([
  'ahora'       => $ahora ? $ahora[0]['ahora'] : null,
  'paciente'    => $paciente ? $paciente[0]['nombre'] . ' ' . $paciente[0]['apellido'] : null,
  'limites'     => $LIM,
  'pulso'       => ultimo($pdo, 'FrecuenciaCardiaca'),
  'temperatura' => ultimo($pdo, 'Temperatura'),
  'movimiento'  => ultimo($pdo, 'Movimiento'),
  'oxigenacion' => ultimo($pdo, 'Oxigenacion'),
  'resumen'     => ['pulso' => resumen($pdo, 'FrecuenciaCardiaca'), 'temperatura' => resumen($pdo, 'Temperatura'), 'movimiento' => resumen($pdo, 'Movimiento')],
  'alarmas'     => ['total' => count($alertas), 'ultimas' => array_slice($alertas, 0, 6)],
  'serie'       => ['pulso' => serie($pdo, 'FrecuenciaCardiaca'), 'temperatura' => serie($pdo, 'Temperatura'), 'movimiento' => serie($pdo, 'Movimiento')]
], JSON_UNESCAPED_UNICODE);
?>
