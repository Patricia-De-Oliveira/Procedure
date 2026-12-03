CREATE OR REPLACE PROCEDURE aplicar_desconto_sessao(
    IN p_sessao_id INTEGER,
    IN p_percentual NUMERIC
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_status VARCHAR(20);
    v_valor_atual NUMERIC(8, 2);
    v_valor_final NUMERIC(8, 2);
BEGIN
    SELECT status, valor INTO v_status, v_valor_atual
    FROM sessoes
    WHERE id = p_sessao_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Sessão % não encontrada', p_sessao_id;
    END IF;

    IF v_status <> 'agendada' THEN
        RAISE EXCEPTION 'Só é possível aplicar desconto a uma sessão agendada';
    END IF;

    IF p_percentual IS NULL OR p_percentual NOT BETWEEN 1 AND 100 THEN
        RAISE EXCEPTION 'O percentual de desconto deve estar entre 1 e 100';
    END IF;

    v_valor_final := ROUND(v_valor_atual * (100 - p_percentual) / 100, 2);

    IF v_valor_final < 50 THEN
        RAISE EXCEPTION 'O valor final da sessão deve ser de pelo menos R$ 50,00';
    END IF;

    UPDATE sessoes
    SET valor = v_valor_final
    WHERE id = p_sessao_id;
END;
$$;

CREATE OR REPLACE PROCEDURE cadastrar_sessao(
    IN p_paciente_id INTEGER,
    IN p_terapeuta_id INTEGER,
    IN p_sala_id INTEGER,
    IN p_data_hora TIMESTAMP,
    IN p_valor NUMERIC
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pacientes WHERE id = p_paciente_id) THEN
        RAISE EXCEPTION 'Paciente % não encontrado', p_paciente_id;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM terapeutas WHERE id = p_terapeuta_id) THEN
        RAISE EXCEPTION 'Terapeuta % não encontrado', p_terapeuta_id;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM salas WHERE id = p_sala_id) THEN
        RAISE EXCEPTION 'Sala % não encontrada', p_sala_id;
    END IF;

    IF p_data_hora IS NULL OR p_data_hora < clock_timestamp()::TIMESTAMP THEN
        RAISE EXCEPTION 'Informe uma data e hora iguais ou posteriores ao momento atual';
    END IF;

    IF p_valor IS NULL
        OR ROUND(p_valor, 2) <= 0
        OR p_valor >= 'Infinity'::NUMERIC THEN
        RAISE EXCEPTION 'Informe um valor finito e maior que zero em centavos';
    END IF;

    INSERT INTO sessoes (paciente_id, terapeuta_id, sala_id, data_hora, status, valor)
    VALUES (p_paciente_id, p_terapeuta_id, p_sala_id, p_data_hora, 'agendada', p_valor);
END;
$$;

CREATE OR REPLACE PROCEDURE trocar_convenio(
    IN p_paciente_id INTEGER,
    IN p_convenio_novo_id INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_convenio_atual_id INTEGER;
BEGIN
    SELECT convenio_id INTO v_convenio_atual_id
    FROM pacientes
    WHERE id = p_paciente_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Paciente % não encontrado', p_paciente_id;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM convenios WHERE id = p_convenio_novo_id) THEN
        RAISE EXCEPTION 'Convênio % não encontrado', p_convenio_novo_id;
    END IF;

    IF v_convenio_atual_id IS NOT DISTINCT FROM p_convenio_novo_id THEN
        RAISE EXCEPTION 'O paciente % já está vinculado ao convênio %',
            p_paciente_id, p_convenio_novo_id;
    END IF;

    UPDATE pacientes
    SET convenio_id = p_convenio_novo_id
    WHERE id = p_paciente_id;
END;
$$;
