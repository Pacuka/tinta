# Jegyhatás Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show each grade's effect on its subject average: "+0,21" in the subject grade list, "Hatás az átlagra: +0,21 (3,85 → 4,06)" in the grade popup.
**Architecture:** Pure helper in `folio/lib/helpers/grade_insights.dart` computes impacts for one subject's grades; GradeTile gets an optional `impact` param; GradeViewable/GradePopup compute it from `GradeProvider.grades` (real grades, not calculator ghosts).
**Tech Stack:** Flutter/Dart, provider, i18n_extension.
**Spec:** docs/superpowers/specs/2026-11-24-jegyhatas-design.md

## Global Constraints
- Counted grades = same set the subject average uses: `type == GradeType.midYear`, `value.weight > 0`, `1 <= value.value <= 5`. Others get no impact (null).
- Order: `date` asc, then `writeDate` asc, then `id` asc.
- First counted grade of a subject: no impact (null).
- Format: two decimals, comma; "+0,21", "−0,15" (U+2212), "±0,00" when |Δ| < 0.005.
- Colors: positive = AppColors green, negative = AppColors red, ±0 = secondary text color.
- Home / new grades / notifications unchanged.

## Review Focus
- Same-day grades → stable order (writeDate, id) so impacts don't flip between refreshes. Test: two grades same date.
- Weight 200% grade → impact uses weights. Test: weighted case.
- Text grades (weight 0) and ghost grades in list → no impact shown, no crash. Test: weight 0 → null.
- Half-year/end-year grades in subject view → no impact. Test: type halfYear → null.
- Calculator mode (ghosts present) → real grades keep their real impact. Covered by using GradeProvider.grades.

---

### Task 1: `gradeImpacts` + `formatImpact` helper
**Files:** Modify `folio/lib/helpers/grade_insights.dart`; Test `folio/test/grade_impact_test.dart`
**Interfaces — Produces:**
- `class GradeImpact { final double before; final double after; double get delta => after - before; }`
- `Map<String, GradeImpact> gradeImpacts(List<Grade> subjectGrades)` keyed by `Grade.id`
- `String formatImpact(double delta)`
- [ ] Step 1: tests: first grade absent from map; 5 then 3 (100%) → 3's delta == -1.0, before 5.0 after 4.0; 4, then 5 at weight 200 → delta == (4+10)/3-4; weight-0 grade absent; halfYear grade absent; same date ordered by writeDate; formatImpact(0.2149)=="+0,21", (-0.15)=="−0,15", (0.004)=="±0,00".
- [ ] Step 2: `cd folio && flutter test test/grade_impact_test.dart` → FAIL (undefined).
- [ ] Step 3: implement (running weighted sum over sorted counted grades).
- [ ] Step 4: test → PASS.
- [ ] Step 5: commit `feat: jegyhatás számolása`.

### Task 2: list + popup UI
**Files:** Modify `folio/lib/ui/widgets/grade/grade_tile.dart` (trailing, isSubjectView non-ghost), `folio_mobile_ui/lib/common/widgets/grade/grade_viewable.dart` (pass impact to tile; popup row), `folio_mobile_ui/lib/common/widgets/grade/grade_view.i18n.dart` (key `impact` hu "Hatás az átlagra", en "Effect on average", de "Wirkung auf den Durchschnitt").
**Interfaces — Consumes:** Task 1.
- [ ] Step 1: GradeTile `final GradeImpact? impact;` trailing = Row(min) [impact text w600 13px colored, 8px gap, date].
- [ ] Step 2: GradeViewable: subject grades = `Provider.of<GradeProvider>(context).grades.where(g.subject == grade.subject)`; `gradeImpacts(...)[grade.id]` → tile (only in subject view) and popup row "Hatás az átlagra: +0,21 (3,85 → 4,06)".
- [ ] Step 3: `flutter analyze` on touched files clean; full `flutter test` passes.
- [ ] Step 4: emulator (tinta-elemzes, demo mode): screenshot subject view + popup.
- [ ] Step 5: commit `feat: jegyhatás a tantárgy oldalán és a jegy ablakában`.
