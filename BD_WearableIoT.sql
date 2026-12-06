-- =========================================================
--  Base de datos oficial del wearable (Reto IoT, Equipo 5)
--  Uso: phpMyAdmin > pestaña SQL > pegar todo > Continuar
-- =========================================================

CREATE DATABASE IF NOT EXISTS WearableIoT
  CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE WearableIoT;

-- ---------- Entidades fuertes ----------

CREATE TABLE Paciente (
  idPaciente      INT AUTO_INCREMENT PRIMARY KEY,
  nombre          VARCHAR(50)  NOT NULL,
  apellido        VARCHAR(60)  NOT NULL,
  telefono        VARCHAR(15)
) ENGINE=InnoDB;

CREATE TABLE Acompanante (
  idAcompanante   INT AUTO_INCREMENT PRIMARY KEY,
  nombre          VARCHAR(50)  NOT NULL,
  apellido        VARCHAR(60)  NOT NULL,
  telefono        VARCHAR(15)  NOT NULL,
  parentesco      VARCHAR(30)
) ENGINE=InnoDB;

-- porta (1:1): la llave de Paciente pasa a Dispositivo y es UNIQUE
CREATE TABLE Dispositivo (
  idDispositivo   INT AUTO_INCREMENT PRIMARY KEY,
  modelo          VARCHAR(40)  NOT NULL,
  fechaRegistro   DATE         NOT NULL DEFAULT (CURDATE()),
  idPaciente      INT          NOT NULL UNIQUE,
  FOREIGN KEY (idPaciente) REFERENCES Paciente(idPaciente)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- tiene (1:N): la llave de Dispositivo pasa a Sensor
CREATE TABLE Sensor (
  idSensor        INT AUTO_INCREMENT PRIMARY KEY,
  modelo          VARCHAR(40)  NOT NULL,
  idDispositivo   INT          NOT NULL,
  FOREIGN KEY (idDispositivo) REFERENCES Dispositivo(idDispositivo)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- genera (1:N): la llave de Sensor pasa a Alerta
CREATE TABLE Alerta (
  idAlerta        INT AUTO_INCREMENT PRIMARY KEY,
  tipo            VARCHAR(40)  NOT NULL,
  gravedad        ENUM('baja','media','alta') NOT NULL,
  fecha           DATE         NOT NULL DEFAULT (CURDATE()),
  hora            TIME         NOT NULL DEFAULT (CURTIME()),
  idSensor        INT          NOT NULL,
  FOREIGN KEY (idSensor) REFERENCES Sensor(idSensor)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------- Entidades débiles (lecturas) ----------
-- Llave primaria = llave del sensor + discriminante (fecha, hora)

CREATE TABLE FrecuenciaCardiaca (
  idSensor        INT          NOT NULL,
  fecha           DATE         NOT NULL DEFAULT (CURDATE()),
  hora            TIME         NOT NULL DEFAULT (CURTIME()),
  valor           SMALLINT     NOT NULL,            -- BPM
  PRIMARY KEY (idSensor, fecha, hora),
  FOREIGN KEY (idSensor) REFERENCES Sensor(idSensor)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE Oxigenacion (
  idSensor        INT          NOT NULL,
  fecha           DATE         NOT NULL DEFAULT (CURDATE()),
  hora            TIME         NOT NULL DEFAULT (CURTIME()),
  valor           DECIMAL(5,2) NOT NULL,            -- % SpO2
  PRIMARY KEY (idSensor, fecha, hora),
  FOREIGN KEY (idSensor) REFERENCES Sensor(idSensor)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE Temperatura (
  idSensor        INT          NOT NULL,
  fecha           DATE         NOT NULL DEFAULT (CURDATE()),
  hora            TIME         NOT NULL DEFAULT (CURTIME()),
  valor           DECIMAL(5,2) NOT NULL,            -- °C
  PRIMARY KEY (idSensor, fecha, hora),
  FOREIGN KEY (idSensor) REFERENCES Sensor(idSensor)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE Movimiento (
  idSensor        INT          NOT NULL,
  fecha           DATE         NOT NULL DEFAULT (CURDATE()),
  hora            TIME         NOT NULL DEFAULT (CURTIME()),
  valor           DECIMAL(5,2) NOT NULL,            -- g
  PRIMARY KEY (idSensor, fecha, hora),
  FOREIGN KEY (idSensor) REFERENCES Sensor(idSensor)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------- Relaciones N:M ----------

CREATE TABLE Monitorea (
  idPaciente      INT NOT NULL,
  idAcompanante   INT NOT NULL,
  PRIMARY KEY (idPaciente, idAcompanante),
  FOREIGN KEY (idPaciente) REFERENCES Paciente(idPaciente)
    ON UPDATE CASCADE ON DELETE CASCADE,
  FOREIGN KEY (idAcompanante) REFERENCES Acompanante(idAcompanante)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE Recibe (
  idAcompanante   INT NOT NULL,
  idAlerta        INT NOT NULL,
  PRIMARY KEY (idAcompanante, idAlerta),
  FOREIGN KEY (idAcompanante) REFERENCES Acompanante(idAcompanante)
    ON UPDATE CASCADE ON DELETE CASCADE,
  FOREIGN KEY (idAlerta) REFERENCES Alerta(idAlerta)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------- Datos iniciales de ejemplo (cámbienlos por los reales) ----------
-- Hacen falta para que el ESP32 pueda guardar lecturas: cada lectura
-- debe pertenecer a un sensor que ya exista.

INSERT INTO Paciente (nombre, apellido, telefono)        VALUES ('Paciente', 'De prueba', '5500000000');
INSERT INTO Acompanante (nombre, apellido, telefono, parentesco) VALUES ('Acompañante', 'De prueba', '5511111111', 'Familiar');
INSERT INTO Monitorea (idPaciente, idAcompanante)        VALUES (1, 1);
INSERT INTO Dispositivo (modelo, idPaciente)             VALUES ('ESP32 DevKit V1', 1);
INSERT INTO Sensor (modelo, idDispositivo)               VALUES ('MAX30102', 1);   -- idSensor = 1
INSERT INTO Sensor (modelo, idDispositivo)               VALUES ('MPU6050', 1);    -- idSensor = 2
