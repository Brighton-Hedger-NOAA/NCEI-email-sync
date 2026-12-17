DECLARE
    l_api_key         VARCHAR2(200) := TRIM(owa_util.get_cgi_env('X-API-KEY'));
    l_expected_key    VARCHAR2(200) := 'YOUR_PRIVATE_API_KEY';
    l_s2n_id          VARCHAR2(100);
    l_status          VARCHAR2(30);
    l_link            VARCHAR2(4000);
    l_email_date      VARCHAR2(20);
BEGIN
    IF NVL(l_api_key, 'NONE') != NVL(l_expected_key, 'NONE') THEN
        :status_code := 401;
        RETURN;
    END IF;

    apex_json.parse(:body_text);

    l_s2n_id     := TRIM(apex_json.get_varchar2('s2n_id'));
    l_status     := UPPER(TRIM(apex_json.get_varchar2('status')));
    l_link       := TRIM(apex_json.get_varchar2('accession_link'));
    l_email_date := TRIM(apex_json.get_varchar2('email_date'));

    IF l_s2n_id IS NULL OR l_status IS NULL THEN
        :status_code := 400;
        RETURN;
    END IF;

    -- Replace target_status_table with the live table in your private environment.
    UPDATE target_status_table
       SET status         = l_status,
           accession_link = NVL(NULLIF(l_link, ''), accession_link),
           email_date     = CASE
                               WHEN NULLIF(l_email_date, '') IS NOT NULL THEN TO_DATE(l_email_date, 'YYYY-MM-DD')
                               ELSE email_date
                           END,
           updated_at     = SYSTIMESTAMP
     WHERE s2n_id = l_s2n_id;

    IF SQL%ROWCOUNT = 0 THEN
        INSERT INTO target_status_table (
            s2n_id,
            status,
            accession_link,
            email_date,
            created_at,
            updated_at
        ) VALUES (
            l_s2n_id,
            l_status,
            NULLIF(l_link, ''),
            CASE
                WHEN NULLIF(l_email_date, '') IS NOT NULL THEN TO_DATE(l_email_date, 'YYYY-MM-DD')
                ELSE NULL
            END,
            SYSTIMESTAMP,
            SYSTIMESTAMP
        );
    END IF;

    :status_code := 200;
    owa_util.mime_header('application/json', TRUE);
    htp.prn('{"matched": 1, "updated": 1}');
EXCEPTION
    WHEN OTHERS THEN
        :status_code := 400;
        owa_util.mime_header('application/json', TRUE);
        htp.prn('{"matched": 0, "updated": 0, "error": "Update failed"}');
END;
