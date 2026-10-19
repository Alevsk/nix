---
name: design-review
description: Use when reviewing front-end UI changes (a PR, branch, or running page) for visual consistency, responsiveness, accessibility (WCAG 2.1 AA), and UX quality in a live browser. Triggers on "design review", "UI review", "check the UI changes", "review this page/PR visually".
---

# Design Review

Live environment first: judge the running UI before reading code. Needs a running
preview (local dev server or preview URL) and a browser automation tool
(Playwright or chrome-devtools MCP). If neither is available, say so and fall back
to a code-only review, clearly labeled. Screenshots and DOM snapshots are verbose:
if the harness supports subagents, run the review in one and return only the report.

## Process

0. **Prepare**: read the PR description / request and the diff to scope what changed.
   Open the preview at 1440x900.
1. **Interaction**: run the primary user flow. Check hover, active, focus, disabled
   states, destructive-action confirmations, and perceived responsiveness.
2. **Responsiveness**: screenshot at 1440, 768 and 375 px wide. No horizontal scroll,
   overlap, or clipped content; touch targets usable on mobile.
3. **Visual polish**: alignment and spacing rhythm, typography hierarchy, color
   consistency, image quality, clear visual hierarchy.
4. **Accessibility (WCAG 2.1 AA)**: full keyboard pass (tab order, visible focus,
   Enter/Space activation), semantic HTML, form labels, alt text, contrast >= 4.5:1.
5. **Robustness**: invalid form input, long/overflowing content, loading, empty and
   error states.
6. **Code health**: component reuse over duplication, design tokens over magic numbers,
   existing patterns followed.
7. **Content and console**: copy grammar and clarity; browser console errors/warnings.

## Reporting

- Describe problems and their user impact, not prescriptions
  ("spacing is inconsistent with adjacent cards", not "set margin to 16px").
- Attach a screenshot for every visual issue.
- Triage every finding: **Blocker** (fix now), **High** (fix before merge),
  **Medium** (follow-up), **Nit** (minor polish).

```markdown
### Design Review Summary
[What works well, then overall assessment]

### Findings
#### Blockers
- [Problem + impact + screenshot]
#### High
- [Problem + impact + screenshot]
#### Medium
- [Problem]
#### Nits
- Nit: [Problem]
```
