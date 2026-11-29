-- 06-anadir-partidas.sql · Cómo apuntar resultados. Ejecutar en VS Code como admin.
-- Una línea por partida: (ronda, jugador A, jugador B, ganador). Ganador NULL = empate.
-- Recarga http://localhost/ y la ronda nueva aparece sola.
USE puntdejoc;

-- Ejemplo: ronda 2, Biel contra Dani, gana Dani
INSERT INTO partides (ronda, jugador_a, jugador_b, guanyador) VALUES
    (2, 'Biel', 'Dani', 'Dani');

-- Ejemplo: ronda 3 entera
-- INSERT INTO partides (ronda, jugador_a, jugador_b, guanyador) VALUES
--     (3, 'Aina', 'Dani', 'Aina'),
--     (3, 'Biel', 'Cris', NULL);

-- Corregir un resultado:   UPDATE partides SET guanyador = 'Biel' WHERE id = 4;
-- Borrar una partida:      DELETE FROM partides WHERE id = 4;
SELECT * FROM partides ORDER BY ronda, id;
