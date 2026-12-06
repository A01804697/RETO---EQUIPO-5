<?php
    ini_set('display_errors', 1);
    ini_set('display_startup_errors', 1);
    error_reporting(E_ALL);
    include 'conexion.php';   // Abre la conexión a la Base de datos
    include 'limites.php';
    include 'alertas.php';
    if ($_GET) {
        // Recuperamos los datos enviados: el movimiento (g) y el id del sensor
        $valor = $_GET['valor'];
        $sensor = $_GET['sensor'];

        $sqlInserta = 'INSERT INTO Movimiento (valor, idSensor) VALUES (?, ?)';
        $insertar = $pdo->prepare($sqlInserta);

        try {
            $resultado = $insertar->execute(array($valor, $sensor));
            if ($resultado == true) {
                echo 'Datos guardados correctamente';
                // ¿El valor está fuera de rango? Entonces se genera una alerta
                if ($valor >= $LIM['caida']) {
                    registrarAlerta($pdo, $sensor, 'Posible caída', 'alta');
                    echo ' | Alerta: posible caída';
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
