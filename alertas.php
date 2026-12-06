<?php
    include_once 'telegram.php';

    // Guarda una alerta, la asigna a los acompañantes del paciente y avisa por Telegram
    function registrarAlerta($pdo, $idSensor, $tipo, $gravedad) {
        $sql = 'INSERT INTO Alerta (tipo, gravedad, idSensor) VALUES (?, ?, ?)';
        $pdo->prepare($sql)->execute(array($tipo, $gravedad, $idSensor));
        $idAlerta = $pdo->lastInsertId();

        // Sensor -> Dispositivo -> Paciente -> Monitorea -> Acompañantes
        $sql = 'INSERT INTO Recibe (idAcompanante, idAlerta)
                SELECT m.idAcompanante, ? FROM Sensor s
                JOIN Dispositivo d ON d.idDispositivo = s.idDispositivo
                JOIN Monitorea m   ON m.idPaciente   = d.idPaciente
                WHERE s.idSensor = ?';
        $pdo->prepare($sql)->execute(array($idAlerta, $idSensor));

        // Telegram: solo gravedad media o alta, y máximo un aviso del mismo tipo cada 5 minutos
        if ($gravedad != 'baja') {
            $sql = 'SELECT COUNT(*) FROM Alerta
                    WHERE idSensor = ? AND tipo = ? AND idAlerta <> ?
                      AND TIMESTAMP(fecha, hora) >= NOW() - INTERVAL 5 MINUTE';
            $q = $pdo->prepare($sql);
            $q->execute(array($idSensor, $tipo, $idAlerta));
            if ($q->fetchColumn() == 0) {
                $sql = 'SELECT p.nombre, p.apellido FROM Sensor s
                        JOIN Dispositivo d ON d.idDispositivo = s.idDispositivo
                        JOIN Paciente p    ON p.idPaciente   = d.idPaciente
                        WHERE s.idSensor = ?';
                $q = $pdo->prepare($sql);
                $q->execute(array($idSensor));
                $p = $q->fetch();
                $nombre = $p ? $p['nombre'] . ' ' . $p['apellido'] : 'Paciente';
                $icono = ($gravedad == 'alta') ? '🚨' : '⚠️';
                enviarTelegram($icono . " Alerta WearableIoT\n"
                             . "Paciente: " . $nombre . "\n"
                             . $tipo . " (gravedad " . $gravedad . ")\n"
                             . date('d/m/Y H:i:s'));
            }
        }
        return $idAlerta;
    }
?>
