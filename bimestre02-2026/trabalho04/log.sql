
DROP TRIGGER  IF EXISTS trg_log_consulta ON consulta;
DROP FUNCTION IF EXISTS fn_log_consulta();
DROP TABLE    IF EXISTS log_consulta;

CREATE TABLE log_consulta (
    id_log         SERIAL       PRIMARY KEY,
    id_consulta    INTEGER      NOT NULL,
    operacao       VARCHAR(10)  NOT NULL,
    dados_antigos  JSONB,
    dados_novos    JSONB,
    usuario_bd     VARCHAR(60)  NOT NULL DEFAULT CURRENT_USER,
    data_hora_log  TIMESTAMP    NOT NULL DEFAULT NOW(),
    CONSTRAINT ck_log_operacao CHECK (operacao IN ('INSERT','UPDATE','DELETE'))
);

CREATE OR REPLACE FUNCTION fn_log_consulta()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO log_consulta (id_consulta, operacao, dados_antigos, dados_novos)
        VALUES (NEW.id_consulta, 'INSERT', NULL, TO_JSONB(NEW));
        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN
        IF OLD IS DISTINCT FROM NEW THEN
            INSERT INTO log_consulta (id_consulta, operacao, dados_antigos, dados_novos)
            VALUES (NEW.id_consulta, 'UPDATE', TO_JSONB(OLD), TO_JSONB(NEW));
        END IF;
        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO log_consulta (id_consulta, operacao, dados_antigos, dados_novos)
        VALUES (OLD.id_consulta, 'DELETE', TO_JSONB(OLD), NULL);
        RETURN OLD;
    END IF;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_log_consulta
AFTER INSERT OR UPDATE OR DELETE ON consulta
FOR EACH ROW
EXECUTE FUNCTION fn_log_consulta();


INSERT INTO consulta (id_animal, id_veterinario, data_hora, status, observacoes)
VALUES (1, 5, '2027-01-20 09:00', 'AGENDADA', 'Teste do log');

UPDATE consulta
   SET status = 'CANCELADA'
 WHERE observacoes = 'Teste do log';

UPDATE consulta
   SET observacoes = 'Teste do log - tutor desmarcou'
 WHERE observacoes = 'Teste do log';

DELETE FROM consulta
 WHERE observacoes = 'Teste do log - tutor desmarcou';

SELECT id_log,
       id_consulta,
       operacao,
       usuario_bd,
       TO_CHAR(data_hora_log, 'DD/MM/YYYY HH24:MI:SS') AS data_hora_log
FROM log_consulta
ORDER BY id_log DESC;

SELECT id_log,
       id_consulta,
       dados_antigos ->> 'status'      AS status_antes,
       dados_novos   ->> 'status'      AS status_depois,
       dados_antigos ->> 'observacoes' AS observacao_antes,
       dados_novos   ->> 'observacoes' AS observacao_depois,
       data_hora_log
FROM log_consulta
WHERE operacao = 'UPDATE'
ORDER BY id_log;

SELECT operacao,
       COUNT(*) AS total
FROM log_consulta
GROUP BY operacao
ORDER BY total DESC;