-- =====================================================================
-- Consultas de ejemplo para WearableIoT
-- Copia una consulta a la pestaña SQL de phpMyAdmin y dale "Go".
-- =====================================================================
USE WearableIoT;

-- 1. Todos los pacientes con su dispositivo
SELECT p.idPaciente, p.nombre, p.apellido, d.idDispositivo, d.modelo, d.fechaRegistro
FROM Paciente p
JOIN Dispositivo d ON d.idPaciente = p.idPaciente;

-- 2. Qué acompañantes monitorean a cada paciente
SELECT CONCAT(p.nombre, ' ', p.apellido) AS paciente,
       CONCAT(a.nombre, ' ', a.apellido) AS acompanante, a.parentesco, a.telefono
FROM Monitorea m
JOIN Paciente p    ON p.idPaciente = m.idPaciente
JOIN Acompanante a ON a.idAcompanante = m.idAcompanante
ORDER BY paciente;

-- 3. Pulso de un paciente en un rango de fechas
SELECT f.fecha, f.hora, f.valor AS bpm
FROM FrecuenciaCardiaca f
JOIN Sensor s      ON s.idSensor = f.idSensor
JOIN Dispositivo d ON d.idDispositivo = s.idDispositivo
JOIN Paciente p    ON p.idPaciente = d.idPaciente
WHERE p.nombre = 'Laura'
  AND f.fecha BETWEEN '2026-11-20' AND '2026-11-25'
ORDER BY f.fecha, f.hora;

-- 4. Promedio, mínimo y máximo de pulso por paciente
SELECT CONCAT(p.nombre, ' ', p.apellido) AS paciente,
       ROUND(AVG(f.valor), 1) AS promedio, MIN(f.valor) AS minimo, MAX(f.valor) AS maximo,
       COUNT(*) AS lecturas
FROM FrecuenciaCardiaca f
JOIN Sensor s      ON s.idSensor = f.idSensor
JOIN Dispositivo d ON d.idDispositivo = s.idDispositivo
JOIN Paciente p    ON p.idPaciente = d.idPaciente
GROUP BY p.idPaciente;

-- 5. Temperatura promedio por día de un paciente
SELECT t.fecha, ROUND(AVG(t.valor), 2) AS temp_promedio, MAX(t.valor) AS temp_maxima
FROM Temperatura t
JOIN Sensor s ON s.idSensor = t.idSensor
JOIN Dispositivo d ON d.idDispositivo = s.idDispositivo
WHERE d.idPaciente = (SELECT idPaciente FROM Paciente WHERE nombre = 'Laura')
GROUP BY t.fecha
ORDER BY t.fecha;

-- 6. Lecturas de pulso fuera de lo normal (menos de 50 o más de 120)
SELECT p.nombre, f.fecha, f.hora, f.valor
FROM FrecuenciaCardiaca f
JOIN Sensor s ON s.idSensor = f.idSensor
JOIN Dispositivo d ON d.idDispositivo = s.idDispositivo
JOIN Paciente p ON p.idPaciente = d.idPaciente
WHERE f.valor < 50 OR f.valor > 120
ORDER BY f.valor DESC;

-- 7. Cuántas alertas tiene cada paciente, por tipo
SELECT p.nombre, a.tipo, COUNT(*) AS total
FROM Alerta a
JOIN Sensor s ON s.idSensor = a.idSensor
JOIN Dispositivo d ON d.idDispositivo = s.idDispositivo
JOIN Paciente p ON p.idPaciente = d.idPaciente
GROUP BY p.nombre, a.tipo
ORDER BY p.nombre, total DESC;

-- 8. Pacientes con más de 10 alertas (GROUP BY + HAVING)
SELECT p.nombre, p.apellido, COUNT(*) AS alertas
FROM Alerta a
JOIN Sensor s ON s.idSensor = a.idSensor
JOIN Dispositivo d ON d.idDispositivo = s.idDispositivo
JOIN Paciente p ON p.idPaciente = d.idPaciente
GROUP BY p.idPaciente
HAVING COUNT(*) > 10;

-- 9. Todas las posibles caídas con el acompañante que recibió el aviso
SELECT a.fecha, a.hora, CONCAT(p.nombre, ' ', p.apellido) AS paciente,
       CONCAT(ac.nombre, ' ', ac.apellido) AS avisado_a, ac.telefono
FROM Alerta a
JOIN Recibe r       ON r.idAlerta = a.idAlerta
JOIN Acompanante ac ON ac.idAcompanante = r.idAcompanante
JOIN Sensor s       ON s.idSensor = a.idSensor
JOIN Dispositivo d  ON d.idDispositivo = s.idDispositivo
JOIN Paciente p     ON p.idPaciente = d.idPaciente
WHERE a.tipo = 'Posible caída'
ORDER BY a.fecha, a.hora;

-- 10. Alertas de gravedad alta de la última semana
SELECT a.fecha, a.hora, a.tipo, a.idSensor
FROM Alerta a
WHERE a.gravedad = 'alta'
  AND a.fecha >= DATE_SUB(CURDATE(), INTERVAL 7 DAY)
ORDER BY a.fecha DESC, a.hora DESC;

-- 11. Qué tan activo estuvo cada paciente (% de lecturas en reposo, menos de 0.15 g)
SELECT p.nombre,
       ROUND(100 * SUM(m.valor < 0.15) / COUNT(*), 1) AS porcentaje_reposo,
       MAX(m.valor) AS movimiento_maximo
FROM Movimiento m
JOIN Sensor s ON s.idSensor = m.idSensor
JOIN Dispositivo d ON d.idDispositivo = s.idDispositivo
JOIN Paciente p ON p.idPaciente = d.idPaciente
GROUP BY p.idPaciente;

-- 12. Pulso promedio por hora del día (¿a qué hora sube más?)
SELECT HOUR(hora) AS hora_del_dia, ROUND(AVG(valor), 1) AS pulso_promedio
FROM FrecuenciaCardiaca
GROUP BY HOUR(hora)
ORDER BY hora_del_dia;

-- 13. Pulso y oxigenación de la misma lectura (misma fecha y hora)
SELECT f.fecha, f.hora, f.valor AS bpm, o.valor AS spo2
FROM FrecuenciaCardiaca f
JOIN Oxigenacion o ON o.idSensor = f.idSensor AND o.fecha = f.fecha AND o.hora = f.hora
WHERE o.valor < 92
ORDER BY o.valor;

-- 14. Pacientes que NUNCA han tenido una posible caída (subconsulta con NOT IN)
SELECT nombre, apellido FROM Paciente
WHERE idPaciente NOT IN (
  SELECT d.idPaciente FROM Alerta a
  JOIN Sensor s ON s.idSensor = a.idSensor
  JOIN Dispositivo d ON d.idDispositivo = s.idDispositivo
  WHERE a.tipo = 'Posible caída'
);

-- 15. Última lectura de pulso de cada paciente
SELECT p.nombre, f.fecha, f.hora, f.valor
FROM FrecuenciaCardiaca f
JOIN Sensor s ON s.idSensor = f.idSensor
JOIN Dispositivo d ON d.idDispositivo = s.idDispositivo
JOIN Paciente p ON p.idPaciente = d.idPaciente
WHERE TIMESTAMP(f.fecha, f.hora) = (
  SELECT MAX(TIMESTAMP(f2.fecha, f2.hora)) FROM FrecuenciaCardiaca f2
  WHERE f2.idSensor = f.idSensor
);
