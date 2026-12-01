CREATE OR REPLACE FUNCTION public.get_nilai_santri_aktif_agg(
  p_nama_filter text DEFAULT NULL,
  p_tahun_ajaran text DEFAULT NULL,
  p_semester text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public, pg_temp
AS $function$
WITH source_rows AS MATERIALIZED (
  SELECT
    NULLIF(lower(regexp_replace(btrim(v.stambuk::text), '^0+', '')), '') AS stambuk_key,
    btrim(v.stambuk::text) AS stambuk,
    COALESCE(NULLIF(btrim(v.nama_lengkap::text), ''), '-') AS nama_lengkap,
    COALESCE(NULLIF(btrim(v.kelas::text), ''), '-') AS kelas,
    COALESCE(NULLIF(btrim(v.bagian::text), ''), '-') AS bagian,
    COALESCE(NULLIF(btrim(v.unit_ndalem::text), ''), '-') AS unit_ndalem,
    NULLIF(btrim(v.semester::text), '') AS semester,
    NULLIF(btrim(v.tahun_ajaran::text), '') AS tahun_ajaran,
    CASE
      WHEN btrim(v.nilai::text) ~ '^[+-]?([0-9]+([.,][0-9]*)?|[.,][0-9]+)$'
        THEN replace(btrim(v.nilai::text), ',', '.')::numeric
      ELSE 0::numeric
    END AS nilai
  FROM public.v_nilai_santri_aktif_detail AS v
  WHERE v.stambuk IS NOT NULL
),
aggregates AS (
  SELECT
    s.stambuk_key,
    min(s.stambuk) AS stambuk,
    max(s.nama_lengkap) AS nama_lengkap,
    max(s.kelas) AS kelas,
    max(s.bagian) AS bagian,
    max(s.unit_ndalem) AS unit_ndalem,
    round(sum(s.nilai)) AS total_nilai,
    sum(s.nilai) / count(*) AS rata_rata
  FROM source_rows AS s
  WHERE s.stambuk_key IS NOT NULL
    AND (
      nullif(btrim(p_nama_filter), '') IS NULL
      OR position(lower(btrim(p_nama_filter)) IN lower(s.nama_lengkap)) > 0
    )
    AND (p_tahun_ajaran IS NULL OR s.tahun_ajaran = p_tahun_ajaran)
    AND (p_semester IS NULL OR s.semester = p_semester)
  GROUP BY s.stambuk_key
)
SELECT jsonb_build_object(
  'students',
  COALESCE(
    (
      SELECT jsonb_agg(
        jsonb_build_object(
          'stambuk', a.stambuk,
          'nama_lengkap', a.nama_lengkap,
          'kelas', a.kelas,
          'bagian', a.bagian,
          'unit_ndalem', a.unit_ndalem,
          'total_nilai', a.total_nilai,
          'rata_rata', a.rata_rata
        )
        ORDER BY a.rata_rata DESC, a.nama_lengkap ASC
      )
      FROM aggregates AS a
    ),
    '[]'::jsonb
  ),
  'semesters',
  COALESCE(
    (
      SELECT jsonb_agg(o.semester ORDER BY o.semester)
      FROM (
        SELECT DISTINCT s.semester
        FROM source_rows AS s
        WHERE s.semester IS NOT NULL
      ) AS o
    ),
    '[]'::jsonb
  ),
  'years',
  COALESCE(
    (
      SELECT jsonb_agg(o.tahun_ajaran ORDER BY o.tahun_ajaran DESC)
      FROM (
        SELECT DISTINCT s.tahun_ajaran
        FROM source_rows AS s
        WHERE s.tahun_ajaran IS NOT NULL
      ) AS o
    ),
    '[]'::jsonb
  )
);
$function$;

REVOKE ALL ON FUNCTION public.get_nilai_santri_aktif_agg(text, text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_nilai_santri_aktif_agg(text, text, text) TO anon, authenticated;
