<?php
    ini_set('display_errors', 1);
    ini_set('display_startup_errors', 1);
    error_reporting(E_ALL);
    include 'conexion.php';   // Abre la conexión a la Base de datos
    include 'limites.php';
    include 'alertas.php';
    if ($_GET) {
        // Recuperamos los datos enviados: la oxigenación (% SpO2) y el id del sensor
        $valor = $_GET['valor'];
        $sensor = $_GET['sensor'];

        $sqlInserta = 'INSERT INTO Oxigenacion (valor, idSensor) VALUES (?, ?)';
        $insertar = $pdo->prepare($sqlInserta);

        try {
            $resultado = $insertar->execute(array($valor, $sensor));
            if ($resultado == true) {
                echo 'Datos guardados correctamente';
                // ¿El valor está fuera de rango? Entonces se genera una alerta
                if ($valor < $LIM['spo2Min']) {
                    registrarAlerta($pdo, $sensor, 'Oxigenación baja', $valor < 88 ? 'alta' : 'media');
                    echo ' | Alerta: oxigenación baja';
                }
                $insertar = null;
                $pdo = null;
            } else {
                echo 'Error al insertar ', $resultado;
            }
        } catch(Exception $e) {
            echo $e->getMessage();
        }
    } else {
        echo 'No hay parámetros del método GET';
    }
?>
