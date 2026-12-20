--   STEPS:
--   1. SET app.sim_now
--   2. begin_change(...)
--   3. UPDATE ... SET tx_to = sim_now()
--   4. INSERT the new belief(s);
--
-- Tags: E2 proactive, E3 late entry, E4 correction, E5 real-world end,
--       E6 restart after a gap, E7 role change, E8 retraction, E9 multi-table change

\set ON_ERROR_STOP on
SET client_min_messages = warning;
SET TIME ZONE 'UTC';
SET search_path TO football, public;


-- T02 | E2 + E5 + E9 proactive transfer: Eduard Matei (p5) moves from FC Dunarea to CS Carpati on 1 Aug 2025; agreed and recorded 20 Jul 2025 (12 days ahead).
SET app.sim_now = '2025-07-20 10:00:00+00';
SELECT begin_change('registrar', 'E2/E9: Matei transfer Dunarea -> Carpati from 2025-08-01');

UPDATE contract_version SET tx_to = sim_now()
 WHERE player_id = 5 AND tx_to = tt_end() AND valid_to = vt_end();
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from, valid_to)
SELECT player_id, club_id, contract_type, salary_eur, valid_from, DATE '2025-08-01'
  FROM contract_version WHERE player_id = 5 AND tx_to = sim_now();
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from)
VALUES (5, 2, 'permanent', 95000, '2025-08-01');

UPDATE player_version SET tx_to = sim_now()
 WHERE player_id = 5 AND tx_to = tt_end() AND valid_to = vt_end();
INSERT INTO player_version (player_id, market_value_eur, valid_from, valid_to)
SELECT player_id, market_value_eur, valid_from, DATE '2025-08-01'
  FROM player_version WHERE player_id = 5 AND tx_to = sim_now();
INSERT INTO player_version (player_id, market_value_eur, valid_from)
SELECT player_id, 750000, DATE '2025-08-01'
  FROM player_version WHERE player_id = 5 AND tx_to = sim_now();


-- T03 | E3 late entry: Gelu Marinescu (p61) signed for Steaua Nordului on 5 Aug 2025, paperwork recorded 18 Aug 2025 (13 days late). Salary typed wrong: 250000.
SET app.sim_now = '2025-08-18 12:00:00+00';
SELECT begin_change('clerk', 'E3: Marinescu signs for Steaua Nordului, recorded 13 days late');

INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from)
VALUES (61, 3, 'permanent', 250000, '2025-08-05');


-- T04 | E4 correction (wrong value): Marinescu's salary is 25000, not 250000.
SET app.sim_now = '2025-08-25 09:30:00+00';
SELECT begin_change('clerk', 'E4: correct Marinescu salary 250000 -> 25000 (typo)', 'correction');

UPDATE contract_version SET tx_to = sim_now()
 WHERE player_id = 61 AND tx_to = tt_end();
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from)
VALUES (61, 3, 'permanent', 25000, '2025-08-05');


-- T05 | E2 + E5 proactive loan: Razvan Moldovan (p15) loaned CS Carpati -> Rapid Delta from 1 Sep 2025 until the end of the season (valid_to 1 Jul 2026).
SET app.sim_now = '2025-08-28 15:00:00+00';
SELECT begin_change('registrar', 'E2: Moldovan loaned to Rapid Delta 2025-09-01 .. 2026-07-01');

UPDATE contract_version SET tx_to = sim_now()
 WHERE player_id = 15 AND tx_to = tt_end() AND valid_to = vt_end();
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from, valid_to)
SELECT player_id, club_id, contract_type, salary_eur, valid_from, DATE '2025-09-01'
  FROM contract_version WHERE player_id = 15 AND tx_to = sim_now();
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from, valid_to)
VALUES (15, 6, 'loan', 40000, '2025-09-01', '2026-07-01');


-- T06 | E3 + E7 coach sacked (late, mid-season): Olimpia Mures sacked Victor Lungu; a clerk records on 12 Nov that Florin Neagu took over on 1 Nov (11 days late).
SET app.sim_now = '2025-11-12 14:00:00+00';
SELECT begin_change('clerk', 'E3/E7: Lungu sacked at Olimpia Mures, Neagu from 2025-11-01');

UPDATE head_coach_version SET tx_to = sim_now()
 WHERE club_id = 4 AND tx_to = tt_end() AND valid_to = vt_end();
INSERT INTO head_coach_version (club_id, coach_id, appointment, valid_from, valid_to)
VALUES (4, 4, 'permanent', '2025-07-01', '2025-11-01');
INSERT INTO head_coach_version (club_id, coach_id, appointment, valid_from)
VALUES (4, 7, 'permanent', '2025-11-01');


-- T07 | E4 + E7 disputed date: the handover was really on 4 Nov, not 1 Nov.
-- Who coached Olimpia Mures on 2 Nov 2025?
-- known 5 Nov -> Lungu, known 15 Nov -> Neagu, known today -> Lungu.
SET app.sim_now = '2025-11-20 11:00:00+00';
SELECT begin_change('legal', 'E4/E7: Lungu/Neagu handover date disputed, corrected to 2025-11-04', 'correction');

UPDATE head_coach_version SET tx_to = sim_now()
 WHERE club_id = 4 AND tx_to = tt_end();                 -- closes both current beliefs
INSERT INTO head_coach_version (club_id, coach_id, appointment, valid_from, valid_to)
VALUES (4, 4, 'permanent', '2025-07-01', '2025-11-04');
INSERT INTO head_coach_version (club_id, coach_id, appointment, valid_from)
VALUES (4, 7, 'permanent', '2025-11-04');


-- T08 | E2 + E6 proactive loan with planned return: Joao Pereira (p45) loaned
-- Viitorul Banat -> FC Dunarea from 15 Jan 2026, back at Viitorul from 1 Jul 2026
SET app.sim_now = '2026-01-10 10:00:00+00';
SELECT begin_change('registrar', 'E2/E6: Pereira loan to FC Dunarea 2026-01-15 .. 2026-07-01, then returns');

UPDATE contract_version SET tx_to = sim_now()
 WHERE player_id = 45 AND tx_to = tt_end() AND valid_to = vt_end();
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from, valid_to)
SELECT player_id, club_id, contract_type, salary_eur, valid_from, DATE '2026-01-15'
  FROM contract_version WHERE player_id = 45 AND tx_to = sim_now();
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from, valid_to)
VALUES (45, 1, 'loan', 50000, '2026-01-15', '2026-07-01');
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from)
SELECT player_id, club_id, contract_type, salary_eur, DATE '2026-07-01'
  FROM contract_version WHERE player_id = 45 AND tx_to = sim_now();


-- T09 | E3 + E5 late release: Olimpia Mures released Eugen Moraru (p40) on 31 Dec 2025, recorded 12 Jan 2026 (12 days late).
SET app.sim_now = '2026-01-12 16:00:00+00';
SELECT begin_change('clerk', 'E3/E5: Moraru released by Olimpia Mures on 2025-12-31');

UPDATE contract_version SET tx_to = sim_now()
 WHERE player_id = 40 AND tx_to = tt_end() AND valid_to = vt_end();
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from, valid_to)
SELECT player_id, club_id, contract_type, salary_eur, valid_from, DATE '2025-12-31'
  FROM contract_version WHERE player_id = 40 AND tx_to = sim_now();


-- T10 | E4 correction (wrong date): Moraru actually left on 20 Dec 2025.
SET app.sim_now = '2026-01-19 10:00:00+00';
SELECT begin_change('clerk', 'E4: Moraru release date corrected 2025-12-31 -> 2025-12-20', 'correction');

UPDATE contract_version SET tx_to = sim_now()
 WHERE player_id = 40 AND tx_to = tt_end();
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from, valid_to)
SELECT player_id, club_id, contract_type, salary_eur, valid_from, DATE '2025-12-20'
  FROM contract_version WHERE player_id = 40 AND tx_to = sim_now();


-- T11 | E3 late entry (numeric attribute): Stefan Neacsu's market value was revalued to 1 200 000 from 1 Jan 2026, recorded 20 Jan (19 days late).
SET app.sim_now = '2026-01-20 09:00:00+00';
SELECT begin_change('analyst', 'E3: Neacsu market value 1 200 000 from 2026-01-01');

UPDATE player_version SET tx_to = sim_now()
 WHERE player_id = 33 AND tx_to = tt_end() AND valid_to = vt_end();
INSERT INTO player_version (player_id, market_value_eur, valid_from, valid_to)
SELECT player_id, market_value_eur, valid_from, DATE '2026-01-01'
  FROM player_version WHERE player_id = 33 AND tx_to = sim_now();
INSERT INTO player_version (player_id, market_value_eur, valid_from)
SELECT player_id, 1200000, DATE '2026-01-01'
  FROM player_version WHERE player_id = 33 AND tx_to = sim_now();


-- T12 | E3 + E5 + E9 transfer registered after the window closed: Gabriel Ionita
-- moved Steaua Nordului -> Viitorul Banat on 30 Jan 2026 (window open until 2 Feb), but it was registered on 10 Feb (11 days late). Market value updated in same tx.
SET app.sim_now = '2026-02-10 13:00:00+00';
SELECT begin_change('registrar', 'E3/E9: Ionita transfer Steaua -> Viitorul on 2026-01-30, registered after window');

UPDATE contract_version SET tx_to = sim_now()
 WHERE player_id = 25 AND tx_to = tt_end() AND valid_to = vt_end();
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from, valid_to)
SELECT player_id, club_id, contract_type, salary_eur, valid_from, DATE '2026-01-30'
  FROM contract_version WHERE player_id = 25 AND tx_to = sim_now();
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from)
VALUES (25, 5, 'permanent', 110000, '2026-01-30');

UPDATE player_version SET tx_to = sim_now()
 WHERE player_id = 25 AND tx_to = tt_end() AND valid_to = vt_end();
INSERT INTO player_version (player_id, market_value_eur, valid_from, valid_to)
SELECT player_id, market_value_eur, valid_from, DATE '2026-01-30'
  FROM player_version WHERE player_id = 25 AND tx_to = sim_now();
INSERT INTO player_version (player_id, market_value_eur, valid_from)
SELECT player_id, 900000, DATE '2026-01-30'
  FROM player_version WHERE player_id = 25 AND tx_to = sim_now();


-- T13 | E7 mid-season, on time: CS Carpati sacks Mircea Lazarescu on 15 Feb 2026; Cristian Dobre takes over as interim the same day.
SET app.sim_now = '2026-02-15 18:00:00+00';
SELECT begin_change('club secretary', 'E7: Lazarescu sacked at CS Carpati, Dobre interim from 2026-02-15');

UPDATE head_coach_version SET tx_to = sim_now()
 WHERE club_id = 2 AND tx_to = tt_end() AND valid_to = vt_end();
INSERT INTO head_coach_version (club_id, coach_id, appointment, valid_from, valid_to)
VALUES (2, 2, 'permanent', '2025-07-01', '2026-02-15');
INSERT INTO head_coach_version (club_id, coach_id, appointment, valid_from)
VALUES (2, 9, 'interim', '2026-02-15');


-- T14 | E7: Dobre confirmed as permanent head coach from 1 Mar 2026 (two adjacent periods, same holder -> one tenure in Q2).
SET app.sim_now = '2026-03-01 10:00:00+00';
SELECT begin_change('club secretary', 'E7: Dobre confirmed permanent at CS Carpati from 2026-03-01');

UPDATE head_coach_version SET tx_to = sim_now()
 WHERE club_id = 2 AND tx_to = tt_end() AND valid_to = vt_end();
INSERT INTO head_coach_version (club_id, coach_id, appointment, valid_from, valid_to)
VALUES (2, 9, 'interim', '2026-02-15', '2026-03-01');
INSERT INTO head_coach_version (club_id, coach_id, appointment, valid_from)
VALUES (2, 9, 'permanent', '2026-03-01');


-- T15 | E5 real-world end: Dorin Stanciu (p58) and Rapid Delta terminate the contract by mutual consent on 28 Feb 2026 (recorded 2 Mar).
SET app.sim_now = '2026-03-02 11:00:00+00';
SELECT begin_change('registrar', 'E5: Stanciu contract with Rapid Delta terminated on 2026-02-28');

UPDATE contract_version SET tx_to = sim_now()
 WHERE player_id = 58 AND tx_to = tt_end() AND valid_to = vt_end();
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from, valid_to)
SELECT player_id, club_id, contract_type, salary_eur, valid_from, DATE '2026-02-28'
  FROM contract_version WHERE player_id = 58 AND tx_to = sim_now();


-- T16 | E6 restart after a gap: Eugen Moraru (p40) re-signs for Olimpia Mures from 1 Mar 2026 (gap 20 Dec 2025 .. 1 Mar 2026).
SET app.sim_now = '2026-03-03 12:00:00+00';
SELECT begin_change('registrar', 'E6: Moraru re-signs for Olimpia Mures from 2026-03-01');

INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from)
VALUES (40, 4, 'permanent', 55000, '2026-03-01');


-- T17 | E3 late entry: Liviu Paraschiv (p63) signed for Rapid Delta on 1 Mar 2026, recorded 9 Mar (8 days late).
SET app.sim_now = '2026-03-09 09:00:00+00';
SELECT begin_change('clerk', 'E3: Paraschiv signs for Rapid Delta on 2026-03-01, recorded 8 days late');

INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from)
VALUES (63, 6, 'permanent', 45000, '2026-03-01');


-- T18 | E2 + E5 + E6 loan cut short: CS Carpati recalls Moldovan (p15) from Rapid Delta effective 15 Mar 2026 (recorded 10 Mar). Loan ends early, he restarts at Carpati.
SET app.sim_now = '2026-03-10 15:00:00+00';
SELECT begin_change('registrar', 'E2/E5/E6: Moldovan loan cut short, back at CS Carpati from 2026-03-15');

UPDATE contract_version SET tx_to = sim_now()
 WHERE player_id = 15 AND club_id = 6 AND tx_to = tt_end();
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from, valid_to)
SELECT player_id, club_id, contract_type, salary_eur, valid_from, DATE '2026-03-15'
  FROM contract_version WHERE player_id = 15 AND tx_to = sim_now();
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from)
SELECT player_id, club_id, contract_type, salary_eur, DATE '2026-03-15'
  FROM contract_version WHERE player_id = 15 AND club_id = 2 AND tx_to = tt_end();


-- T19 | E8 (part 1) erroneous insert: a clerk registers Marian Cojocaru (p64) at FC Dunarea from 2 Apr 2026 - the paperwork belonged to a trial player.
SET app.sim_now = '2026-04-02 10:00:00+00';
SELECT begin_change('clerk', 'Cojocaru registered at FC Dunarea (entered by mistake)');

INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from)
VALUES (64, 1, 'permanent', 30000, '2026-04-02');


-- T20 | E8 (part 2) retraction "never true": close transaction time only, no replacement.
SET app.sim_now = '2026-04-03 09:00:00+00';
SELECT begin_change('clerk', 'E8: retract Cojocaru registration at FC Dunarea - never true', 'retraction');

UPDATE contract_version SET tx_to = sim_now()
 WHERE player_id = 64 AND club_id = 1 AND tx_to = tt_end();


-- T21 | E2 + E5 proactive end: Pierre Dubois (p50) announces he retires at the end of the season; contract with Viitorul Banat ends 1 Jul 2026 (recorded 2 May).
SET app.sim_now = '2026-05-02 10:00:00+00';
SELECT begin_change('registrar', 'E2/E5: Dubois retires, contract ends 2026-07-01');

UPDATE contract_version SET tx_to = sim_now()
 WHERE player_id = 50 AND tx_to = tt_end() AND valid_to = vt_end();
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from, valid_to)
SELECT player_id, club_id, contract_type, salary_eur, valid_from, DATE '2026-07-01'
  FROM contract_version WHERE player_id = 50 AND tx_to = sim_now();


-- T22 | E2 + E7 proactive role change: Radu Ilie leaves Rapid Delta at the end of the season; Sorin Toma appointed from 1 Jul 2026 (announced 20 May).
SET app.sim_now = '2026-05-20 12:00:00+00';
SELECT begin_change('club secretary', 'E2/E7: Toma head coach of Rapid Delta from 2026-07-01');

UPDATE head_coach_version SET tx_to = sim_now()
 WHERE club_id = 6 AND tx_to = tt_end() AND valid_to = vt_end();
INSERT INTO head_coach_version (club_id, coach_id, appointment, valid_from, valid_to)
VALUES (6, 6, 'permanent', '2025-07-01', '2026-07-01');
INSERT INTO head_coach_version (club_id, coach_id, appointment, valid_from)
VALUES (6, 8, 'permanent', '2026-07-01');


-- T23 | E2 pre-contract: Iosif Bucur (p62) joins Viitorul Banat from 1 Jul 2026.
SET app.sim_now = '2026-05-28 14:00:00+00';
SELECT begin_change('registrar', 'E2: Bucur pre-contract with Viitorul Banat from 2026-07-01');

INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from)
VALUES (62, 5, 'permanent', 70000, '2026-07-01');


-- T24 | E2 salary raise agreed in advance: Catalin Florea (p21) at Steaua Nordului earns 140000 from 1 Jul 2026 (recorded 10 Jun).
SET app.sim_now = '2026-06-10 10:00:00+00';
SELECT begin_change('registrar', 'E2: Florea salary raise to 140000 from 2026-07-01');

UPDATE contract_version SET tx_to = sim_now()
 WHERE player_id = 21 AND tx_to = tt_end() AND valid_to = vt_end();
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from, valid_to)
SELECT player_id, club_id, contract_type, salary_eur, valid_from, DATE '2026-07-01'
  FROM contract_version WHERE player_id = 21 AND tx_to = sim_now();
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from)
VALUES (21, 3, 'permanent', 140000, '2026-07-01');


-- T25 | E5 + E6 return after a gap: Eduard Matei (p5) leaves CS Carpati and returns to FC Dunarea on 1 Jul 2026 (recorded 3 Jul).
SET app.sim_now = '2026-07-03 16:00:00+00';
SELECT begin_change('registrar', 'E5/E6: Matei returns to FC Dunarea from 2026-07-01');

UPDATE contract_version SET tx_to = sim_now()
 WHERE player_id = 5 AND tx_to = tt_end() AND valid_to = vt_end();
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from, valid_to)
SELECT player_id, club_id, contract_type, salary_eur, valid_from, DATE '2026-07-01'
  FROM contract_version WHERE player_id = 5 AND tx_to = sim_now();
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from)
VALUES (5, 1, 'permanent', 100000, '2026-07-01');


-- T26 | E4 correction (wrong value): Ionita's (p25) salary at Viitorul is 101000, not 110000.
SET app.sim_now = '2026-07-20 10:00:00+00';
SELECT begin_change('auditor', 'E4: Ionita salary corrected 110000 -> 101000', 'correction');

UPDATE contract_version SET tx_to = sim_now()
 WHERE player_id = 25 AND club_id = 5 AND tx_to = tt_end();
INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from)
VALUES (25, 5, 'permanent', 101000, '2026-01-30');


-- T27 | Summer window signing, on time: Marian Cojocaru (p64) really joins CS Carpati on 20 Aug 2026.
SET app.sim_now = '2026-08-20 11:00:00+00';
SELECT begin_change('registrar', 'Cojocaru signs for CS Carpati from 2026-08-20');

INSERT INTO contract_version (player_id, club_id, contract_type, salary_eur, valid_from)
VALUES (64, 2, 'permanent', 35000, '2026-08-20');

RESET app.sim_now;
