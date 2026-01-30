-- ============================================================================
-- Generate Team Roster Table (PDF Format)
-- ============================================================================
-- This query generates a table similar to the PDF format showing all teams
-- with their positions, stats, skills, and skill categories
-- Ordered alphabetically by team name
-- ============================================================================

WITH position_skills_base AS (
    -- Base position skills
    SELECT 
        p.id AS position_id,
        s.id AS skill_id,
        s.name AS skill_name,
        ps.value,
        ps.target
    FROM 
        blood_bowl.positions p
        INNER JOIN blood_bowl.position_skills ps ON p.id = ps.position_id
        INNER JOIN blood_bowl.skills s ON ps.skill_id = s.id
),
position_skills_team AS (
    -- Team-specific skill overrides
    SELECT 
        ttps.team_type_id,
        ttps.position_id,
        ttps.skill_id,
        s.name AS skill_name,
        ttps.value,
        ttps.target
    FROM 
        blood_bowl.team_type_position_skills ttps
        INNER JOIN blood_bowl.skills s ON ttps.skill_id = s.id
),
position_skills_combined AS (
    -- Combine base and team-specific skills (team-specific overrides base)
    SELECT DISTINCT
        ttp.team_type_id,
        ttp.position_id,
        COALESCE(ttps.skill_id, psb.skill_id) AS skill_id,
        COALESCE(ttps.skill_name, psb.skill_name) AS skill_name,
        COALESCE(ttps.value, psb.value) AS value,
        COALESCE(ttps.target, psb.target) AS target
    FROM 
        blood_bowl.team_type_positions ttp
        LEFT JOIN position_skills_base psb ON ttp.position_id = psb.position_id
        LEFT JOIN position_skills_team ttps ON ttp.team_type_id = ttps.team_type_id 
            AND ttp.position_id = ttps.position_id 
            AND psb.skill_id = ttps.skill_id
    WHERE 
        COALESCE(ttps.skill_id, psb.skill_id) IS NOT NULL
),
position_primary_categories_combined AS (
    -- Base primary categories
    SELECT 
        ttp.team_type_id,
        ttp.position_id,
        psc.skill_category_abbreviation
    FROM 
        blood_bowl.team_type_positions ttp
        INNER JOIN blood_bowl.position_primary_skill_categories psc ON ttp.position_id = psc.position_id
    
    UNION
    
    -- Additional primary categories from team-specific mappings
    SELECT 
        ttppsc.team_type_id,
        ttppsc.position_id,
        ttppsc.skill_category_abbreviation
    FROM 
        blood_bowl.team_type_position_additional_primary_skill_categories ttppsc
),
position_secondary_categories_combined AS (
    -- Base secondary categories
    SELECT 
        ttp.team_type_id,
        ttp.position_id,
        ssc.skill_category_abbreviation
    FROM 
        blood_bowl.team_type_positions ttp
        INNER JOIN blood_bowl.position_secondary_skill_categories ssc ON ttp.position_id = ssc.position_id
    
    UNION
    
    -- Additional secondary categories from team-specific mappings
    SELECT 
        ttpsc.team_type_id,
        ttpsc.position_id,
        ttpsc.skill_category_abbreviation
    FROM 
        blood_bowl.team_type_position_additional_secondary_skill_categories ttpsc
),
keywords_agg AS (
    SELECT 
        pk.position_id,
        STRING_AGG(k.keyword, ', ' ORDER BY k.keyword) AS keyword_list
    FROM 
        blood_bowl.position_keywords pk
        INNER JOIN blood_bowl.keywords k ON pk.keyword = k.keyword
    GROUP BY 
        pk.position_id
)
SELECT 
    tt.name AS team_name,
    ttp.max_quantity AS qty,
    p.name || 
        CASE 
            WHEN ka.keyword_list IS NOT NULL AND ka.keyword_list != '' 
            THEN ' (' || ka.keyword_list || ')'
            ELSE ''
        END AS position,
    p.cost,
    p.move_allowance AS ma,
    p.strength AS st,
    p.agility AS ag,
    p.passing_ability AS pa,
    p.armor_value AS av,
    COALESCE(
        (SELECT STRING_AGG(skill_display, ', ' ORDER BY skill_display)
         FROM (
             SELECT DISTINCT
                 psc.skill_name || 
                 CASE 
                     WHEN psc.value IS NOT NULL AND psc.value != 0 
                     THEN ' (' || psc.value || ')'
                     ELSE ''
                 END ||
                 CASE 
                     WHEN psc.target IS NOT NULL 
                     THEN ' (' || psc.target || ')'
                     ELSE ''
                 END AS skill_display
             FROM position_skills_combined psc
             WHERE psc.team_type_id = ttp.team_type_id 
                 AND psc.position_id = ttp.position_id
         ) skill_list
        ), 
        'None'
    ) AS skills_and_traits,
    COALESCE(
        (SELECT STRING_AGG(cat, ', ' ORDER BY cat)
         FROM (
             SELECT DISTINCT ppc.skill_category_abbreviation AS cat
             FROM position_primary_categories_combined ppc
             WHERE ppc.team_type_id = ttp.team_type_id 
                 AND ppc.position_id = ttp.position_id
         ) cat_list
        ), 
        ''
    ) AS primary_categories,
    COALESCE(
        (SELECT STRING_AGG(cat, ', ' ORDER BY cat)
         FROM (
             SELECT DISTINCT psc.skill_category_abbreviation AS cat
             FROM position_secondary_categories_combined psc
             WHERE psc.team_type_id = ttp.team_type_id 
                 AND psc.position_id = ttp.position_id
         ) cat_list
        ), 
        ''
    ) AS secondary_categories
FROM 
    blood_bowl.team_types tt
    INNER JOIN blood_bowl.team_type_positions ttp ON tt.id = ttp.team_type_id
    INNER JOIN blood_bowl.positions p ON ttp.position_id = p.id
    LEFT JOIN keywords_agg ka ON p.id = ka.position_id
ORDER BY 
    tt.name ASC,
    p.cost ASC;
