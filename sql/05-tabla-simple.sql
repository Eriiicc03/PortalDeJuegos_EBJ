-- 05-tabla-simple.sql · El torneo pasa a ser UNA sola tabla: partides.
-- Cada fila es una partida jugada: ronda, los dos jugadores y quién ganó.
-- guanyador = NULL significa empate. Los participantes salen solos de esta tabla.
-- (Las actividades del portal siguen en jocs y activitats.)
USE puntdejoc;

DROP TABLE IF EXISTS partides;
DROP TABLE IF EXISTS rondes;
DROP TABLE IF EXISTS inscripcions;

CREATE TABLE partides (
    id INT AUTO_INCREMENT PRIMARY KEY,
    ronda INT NOT NULL,
    jugador_a VARCHAR(60) NOT NULL,
    jugador_b VARCHAR(60) NOT NULL,
    guanyador VARCHAR(60) NULL,          -- NULL = empate
    CHECK (ronda > 0),
    CHECK (jugador_a <> jugador_b),
    CHECK (guanyador IS NULL OR guanyador = jugador_a OR guanyador = jugador_b)
) ENGINE=InnoDB;

-- Partidas ya jugadas (las que estaban pendientes no se apuntan)
INSERT INTO partides (ronda, jugador_a, jugador_b, guanyador) VALUES
    (1, 'Aina', 'Biel', 'Aina'),
    (1, 'Cris', 'Dani', NULL),
    (2, 'Aina', 'Cris', 'Cris');

SELECT * FROM partides;
