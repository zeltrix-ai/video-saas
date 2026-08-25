from pathlib import Path

from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.style import WD_STYLE_TYPE
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor


OUTPUT = Path(r"E:\Clip SAAS\deliverables\BATS_Product_Specification_Package_Guide.docx")

BLUE = "2E74B5"
DARK_BLUE = "1F4D78"
NAVY = "17365D"
MUTED = "667085"
LIGHT_BLUE = "E8EEF5"
LIGHT_GRAY = "F4F6F9"
BORDER = "D0D5DD"
INK = "1F2937"


def set_cell_margins(cell, top=100, start=120, bottom=100, end=120):
    tc = cell._tc
    tc_pr = tc.get_or_add_tcPr()
    tc_mar = tc_pr.first_child_found_in("w:tcMar")
    if tc_mar is None:
        tc_mar = OxmlElement("w:tcMar")
        tc_pr.append(tc_mar)
    for margin, value in (("top", top), ("start", start), ("bottom", bottom), ("end", end)):
        node = tc_mar.find(qn(f"w:{margin}"))
        if node is None:
            node = OxmlElement(f"w:{margin}")
            tc_mar.append(node)
        node.set(qn("w:w"), str(value))
        node.set(qn("w:type"), "dxa")


def set_cell_shading(cell, fill):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = tc_pr.find(qn("w:shd"))
    if shd is None:
        shd = OxmlElement("w:shd")
        tc_pr.append(shd)
    shd.set(qn("w:fill"), fill)


def set_repeat_table_header(row):
    tr_pr = row._tr.get_or_add_trPr()
    tbl_header = OxmlElement("w:tblHeader")
    tbl_header.set(qn("w:val"), "true")
    tr_pr.append(tbl_header)


def set_table_borders(table, color=BORDER, size="6"):
    tbl_pr = table._tbl.tblPr
    borders = tbl_pr.first_child_found_in("w:tblBorders")
    if borders is None:
        borders = OxmlElement("w:tblBorders")
        tbl_pr.append(borders)
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        tag = borders.find(qn(f"w:{edge}"))
        if tag is None:
            tag = OxmlElement(f"w:{edge}")
            borders.append(tag)
        tag.set(qn("w:val"), "single")
        tag.set(qn("w:sz"), size)
        tag.set(qn("w:space"), "0")
        tag.set(qn("w:color"), color)


def set_table_geometry(table, widths_dxa, indent_dxa=120):
    table.autofit = False
    tbl_pr = table._tbl.tblPr

    tbl_w = tbl_pr.first_child_found_in("w:tblW")
    if tbl_w is None:
        tbl_w = OxmlElement("w:tblW")
        tbl_pr.append(tbl_w)
    tbl_w.set(qn("w:w"), str(sum(widths_dxa)))
    tbl_w.set(qn("w:type"), "dxa")

    tbl_ind = tbl_pr.first_child_found_in("w:tblInd")
    if tbl_ind is None:
        tbl_ind = OxmlElement("w:tblInd")
        tbl_pr.append(tbl_ind)
    tbl_ind.set(qn("w:w"), str(indent_dxa))
    tbl_ind.set(qn("w:type"), "dxa")

    grid = table._tbl.tblGrid
    for child in list(grid):
        grid.remove(child)
    for width in widths_dxa:
        col = OxmlElement("w:gridCol")
        col.set(qn("w:w"), str(width))
        grid.append(col)

    for row in table.rows:
        for index, cell in enumerate(row.cells):
            tc_pr = cell._tc.get_or_add_tcPr()
            tc_w = tc_pr.first_child_found_in("w:tcW")
            if tc_w is None:
                tc_w = OxmlElement("w:tcW")
                tc_pr.append(tc_w)
            tc_w.set(qn("w:w"), str(widths_dxa[index]))
            tc_w.set(qn("w:type"), "dxa")
            set_cell_margins(cell)


def set_run_font(run, name="Calibri", size=11, color=INK, bold=None, italic=None):
    run.font.name = name
    run._element.get_or_add_rPr().rFonts.set(qn("w:ascii"), name)
    run._element.get_or_add_rPr().rFonts.set(qn("w:hAnsi"), name)
    run.font.size = Pt(size)
    run.font.color.rgb = RGBColor.from_string(color)
    if bold is not None:
        run.bold = bold
    if italic is not None:
        run.italic = italic


def shade_paragraph(paragraph, fill, border=None):
    p_pr = paragraph._p.get_or_add_pPr()
    shd = p_pr.find(qn("w:shd"))
    if shd is None:
        shd = OxmlElement("w:shd")
        p_pr.append(shd)
    shd.set(qn("w:fill"), fill)
    if border:
        p_bdr = p_pr.find(qn("w:pBdr"))
        if p_bdr is None:
            p_bdr = OxmlElement("w:pBdr")
            p_pr.append(p_bdr)
        for edge in ("top", "left", "bottom", "right"):
            element = OxmlElement(f"w:{edge}")
            element.set(qn("w:val"), "single")
            element.set(qn("w:sz"), "4")
            element.set(qn("w:space"), "5")
            element.set(qn("w:color"), border)
            p_bdr.append(element)


def add_field(paragraph, instruction):
    run = paragraph.add_run()
    begin = OxmlElement("w:fldChar")
    begin.set(qn("w:fldCharType"), "begin")
    instr = OxmlElement("w:instrText")
    instr.set(qn("xml:space"), "preserve")
    instr.text = instruction
    separate = OxmlElement("w:fldChar")
    separate.set(qn("w:fldCharType"), "separate")
    text = OxmlElement("w:t")
    text.text = "1"
    end = OxmlElement("w:fldChar")
    end.set(qn("w:fldCharType"), "end")
    run._r.extend([begin, instr, separate, text, end])


def add_bullet(doc, text):
    paragraph = doc.add_paragraph(style="List Bullet")
    paragraph.paragraph_format.space_after = Pt(4)
    paragraph.paragraph_format.line_spacing = 1.25
    set_run_font(paragraph.add_run(text))
    return paragraph


def create_decimal_numbering(doc):
    numbering = doc.part.numbering_part.element
    abstract_ids = [
        int(node.get(qn("w:abstractNumId")))
        for node in numbering.findall(qn("w:abstractNum"))
    ]
    num_ids = [
        int(node.get(qn("w:numId")))
        for node in numbering.findall(qn("w:num"))
    ]
    abstract_id = max(abstract_ids, default=-1) + 1
    num_id = max(num_ids, default=0) + 1

    abstract = OxmlElement("w:abstractNum")
    abstract.set(qn("w:abstractNumId"), str(abstract_id))
    multi = OxmlElement("w:multiLevelType")
    multi.set(qn("w:val"), "singleLevel")
    abstract.append(multi)
    level = OxmlElement("w:lvl")
    level.set(qn("w:ilvl"), "0")
    start = OxmlElement("w:start")
    start.set(qn("w:val"), "1")
    level.append(start)
    num_fmt = OxmlElement("w:numFmt")
    num_fmt.set(qn("w:val"), "decimal")
    level.append(num_fmt)
    level_text = OxmlElement("w:lvlText")
    level_text.set(qn("w:val"), "%1.")
    level.append(level_text)
    level_jc = OxmlElement("w:lvlJc")
    level_jc.set(qn("w:val"), "left")
    level.append(level_jc)
    p_pr = OxmlElement("w:pPr")
    tabs = OxmlElement("w:tabs")
    tab = OxmlElement("w:tab")
    tab.set(qn("w:val"), "num")
    tab.set(qn("w:pos"), "540")
    tabs.append(tab)
    p_pr.append(tabs)
    indent = OxmlElement("w:ind")
    indent.set(qn("w:left"), "540")
    indent.set(qn("w:hanging"), "270")
    p_pr.append(indent)
    level.append(p_pr)
    abstract.append(level)
    first_num = numbering.find(qn("w:num"))
    if first_num is None:
        numbering.append(abstract)
    else:
        numbering.insert(list(numbering).index(first_num), abstract)

    num = OxmlElement("w:num")
    num.set(qn("w:numId"), str(num_id))
    abstract_ref = OxmlElement("w:abstractNumId")
    abstract_ref.set(qn("w:val"), str(abstract_id))
    num.append(abstract_ref)
    numbering.append(num)
    return num_id


def add_numbered(doc, text, num_id=None):
    paragraph = doc.add_paragraph(style="List Number" if num_id is None else None)
    if num_id is not None:
        paragraph.paragraph_format.left_indent = Inches(0.375)
        paragraph.paragraph_format.first_line_indent = Inches(-0.188)
        p_pr = paragraph._p.get_or_add_pPr()
        num_pr = OxmlElement("w:numPr")
        ilvl = OxmlElement("w:ilvl")
        ilvl.set(qn("w:val"), "0")
        num_pr.append(ilvl)
        num_id_element = OxmlElement("w:numId")
        num_id_element.set(qn("w:val"), str(num_id))
        num_pr.append(num_id_element)
        p_pr.append(num_pr)
    paragraph.paragraph_format.space_after = Pt(4)
    paragraph.paragraph_format.line_spacing = 1.25
    set_run_font(paragraph.add_run(text))
    return paragraph


def add_path_definition(doc, path, meaning):
    paragraph = doc.add_paragraph()
    paragraph.paragraph_format.space_after = Pt(5)
    paragraph.paragraph_format.line_spacing = 1.2
    set_run_font(paragraph.add_run(path), name="Consolas", size=10, color=NAVY, bold=True)
    set_run_font(paragraph.add_run(" - " + meaning), size=10.5)


def add_code_block(doc, text):
    for index, line in enumerate(text.strip().splitlines()):
        paragraph = doc.add_paragraph()
        paragraph.paragraph_format.left_indent = Inches(0.18)
        paragraph.paragraph_format.right_indent = Inches(0.18)
        paragraph.paragraph_format.space_before = Pt(0 if index else 6)
        paragraph.paragraph_format.space_after = Pt(0)
        paragraph.paragraph_format.line_spacing = 1.05
        shade_paragraph(paragraph, "F6F8FA")
        run = paragraph.add_run(line if line else " ")
        set_run_font(run, name="Consolas", size=8.6, color="24292F")
    spacer = doc.add_paragraph()
    spacer.paragraph_format.space_after = Pt(2)


def add_callout(doc, label, text, fill=LIGHT_BLUE):
    paragraph = doc.add_paragraph()
    paragraph.paragraph_format.left_indent = Inches(0.12)
    paragraph.paragraph_format.right_indent = Inches(0.12)
    paragraph.paragraph_format.space_before = Pt(5)
    paragraph.paragraph_format.space_after = Pt(8)
    paragraph.paragraph_format.line_spacing = 1.2
    shade_paragraph(paragraph, fill, BORDER)
    set_run_font(paragraph.add_run(label + ": "), size=10.5, color=NAVY, bold=True)
    set_run_font(paragraph.add_run(text), size=10.5)


def configure_styles(doc):
    styles = doc.styles
    normal = styles["Normal"]
    normal.font.name = "Calibri"
    normal._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
    normal._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
    normal.font.size = Pt(11)
    normal.font.color.rgb = RGBColor.from_string(INK)
    normal.paragraph_format.space_before = Pt(0)
    normal.paragraph_format.space_after = Pt(6)
    normal.paragraph_format.line_spacing = 1.25

    for name, size, color, before, after in (
        ("Heading 1", 16, BLUE, 18, 10),
        ("Heading 2", 13, BLUE, 14, 7),
        ("Heading 3", 12, DARK_BLUE, 10, 5),
    ):
        style = styles[name]
        style.font.name = "Calibri"
        style._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
        style._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
        style.font.size = Pt(size)
        style.font.bold = True
        style.font.color.rgb = RGBColor.from_string(color)
        style.paragraph_format.space_before = Pt(before)
        style.paragraph_format.space_after = Pt(after)
        style.paragraph_format.keep_with_next = True

    for name in ("List Bullet", "List Number"):
        style = styles[name]
        style.font.name = "Calibri"
        style.font.size = Pt(11)
        style.paragraph_format.left_indent = Inches(0.375)
        style.paragraph_format.first_line_indent = Inches(-0.188)
        style.paragraph_format.space_after = Pt(4)
        style.paragraph_format.line_spacing = 1.25

    if "Prompt Label" not in styles:
        prompt_style = styles.add_style("Prompt Label", WD_STYLE_TYPE.PARAGRAPH)
        prompt_style.font.name = "Calibri"
        prompt_style.font.size = Pt(10)
        prompt_style.font.bold = True
        prompt_style.font.color.rgb = RGBColor.from_string(NAVY)
        prompt_style.paragraph_format.space_before = Pt(8)
        prompt_style.paragraph_format.space_after = Pt(4)


def configure_page(doc):
    section = doc.sections[0]
    section.page_width = Inches(8.5)
    section.page_height = Inches(11)
    section.top_margin = Inches(1)
    section.right_margin = Inches(1)
    section.bottom_margin = Inches(1)
    section.left_margin = Inches(1)
    section.header_distance = Inches(0.492)
    section.footer_distance = Inches(0.492)

    settings = doc.settings._element
    even_odd = settings.find(qn("w:evenAndOddHeaders"))
    if even_odd is not None:
        settings.remove(even_odd)

    for header in (section.header, section.even_page_header, section.first_page_header):
        paragraph = header.paragraphs[0]
        paragraph.clear()
        paragraph.alignment = WD_ALIGN_PARAGRAPH.LEFT
        paragraph.paragraph_format.space_after = Pt(0)

    for footer in (section.footer, section.even_page_footer, section.first_page_footer):
        paragraph = footer.paragraphs[0]
        paragraph.alignment = WD_ALIGN_PARAGRAPH.RIGHT
        paragraph.paragraph_format.space_before = Pt(0)
        set_run_font(paragraph.add_run("Reusable Codex Reference  |  "), size=8.5, color=MUTED)
        add_field(paragraph, "PAGE")


def build_document():
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    doc = Document()
    configure_styles(doc)
    configure_page(doc)

    # Editorial cover pattern, kept compact for a short operator guide.
    spacer = doc.add_paragraph()
    spacer.paragraph_format.space_after = Pt(46)

    kicker = doc.add_paragraph()
    kicker.alignment = WD_ALIGN_PARAGRAPH.CENTER
    kicker.paragraph_format.space_after = Pt(12)
    set_run_font(kicker.add_run("REUSABLE CODEX REFERENCE"), size=10, color=BLUE, bold=True)

    title = doc.add_paragraph()
    title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    title.paragraph_format.space_after = Pt(10)
    set_run_font(title.add_run("BATS Product Specification Package"), size=28, color=NAVY, bold=True)

    subtitle = doc.add_paragraph()
    subtitle.alignment = WD_ALIGN_PARAGRAPH.CENTER
    subtitle.paragraph_format.space_after = Pt(24)
    set_run_font(subtitle.add_run("A repository-native structure for reliable, feature-driven implementation with Codex"), size=13.5, color=MUTED)

    flow = doc.add_paragraph()
    flow.alignment = WD_ALIGN_PARAGRAPH.CENTER
    flow.paragraph_format.space_after = Pt(30)
    set_run_font(flow.add_run("Instructions  ->  Specifications  ->  Roadmap  ->  Tests  ->  Evidence"), size=11, color=BLUE, bold=True)

    add_callout(
        doc,
        "The name to remember",
        "BATS product specification package governed by AGENTS.md.",
        fill=LIGHT_BLUE,
    )

    note = doc.add_paragraph()
    note.alignment = WD_ALIGN_PARAGRAPH.CENTER
    note.paragraph_format.space_before = Pt(16)
    set_run_font(note.add_run("Behavior and Acceptance Test Specification"), size=10.5, color=MUTED, italic=True)

    doc.add_page_break()

    doc.add_heading("What this system is", level=1)
    paragraph = doc.add_paragraph()
    paragraph.add_run(
        "The BATS product specification package is the reusable documentation system we designed to give Codex durable product context, dependency order, acceptance criteria, and evidence rules. It prevents a feature list from becoming a collection of vague implementation requests."
    )

    add_callout(
        doc,
        "Important distinction",
        "AGENTS.md is the repository instruction file Codex reads. \"BATS product specification package\" is our name for the complete specification pattern; it is not one official Codex file format.",
        fill="FFF8E7",
    )

    doc.add_heading("Package structure", level=1)
    add_path_definition(doc, "AGENTS.md", "Permanent operating rules for planning, implementation, testing, evidence, and status changes.")
    add_path_definition(doc, "docs/product/README.md", "The entry point that tells Codex where the canonical product specifications live and how to interpret them.")
    add_path_definition(doc, "docs/product/feature-manifest.json", "The canonical catalog of feature IDs, names, scope, dependencies, and honest implementation statuses.")
    add_path_definition(doc, "docs/product/features/", "One detailed behavior and acceptance contract for each feature.")
    add_path_definition(doc, "docs/product/IMPLEMENTATION_ROADMAP.md", "The dependency-ordered sequence of complete vertical slices.")
    add_path_definition(doc, "docs/product/QA_ACCEPTANCE_MATRIX.md", "The evidence and testing gates required before a feature can be called implemented.")
    add_path_definition(doc, "docs/product/DECISION_LOG.md", "The record of approved changes to feature meaning, scope, exclusions, or acceptance contracts.")

    doc.add_heading("How the pieces work together", level=1)
    steps = [
        "AGENTS.md tells Codex how it must work.",
        "docs/product/README.md routes Codex to the canonical package.",
        "The manifest and individual feature contracts define what must exist.",
        "The roadmap determines what can be implemented next without missing dependencies.",
        "The QA matrix defines the proof required for implementation status.",
        "The decision log protects feature meaning from silent changes.",
    ]
    workflow_numbering = create_decimal_numbering(doc)
    for step in steps:
        add_numbered(doc, step, num_id=workflow_numbering)

    doc.add_heading("Recommended operating cycle", level=2)
    cycle = doc.add_paragraph()
    cycle.alignment = WD_ALIGN_PARAGRAPH.CENTER
    cycle.paragraph_format.space_before = Pt(4)
    cycle.paragraph_format.space_after = Pt(8)
    set_run_font(
        cycle.add_run("Specify  ->  Select one slice  ->  Implement  ->  Test  ->  Save evidence  ->  Update status"),
        size=10.5,
        color=NAVY,
        bold=True,
    )

    setup_heading = doc.add_heading("Copy-and-paste setup prompt", level=1)
    setup_heading.paragraph_format.page_break_before = True
    paragraph = doc.add_paragraph()
    paragraph.add_run(
        "Use this once in a new project when you want Codex to create the specification system before feature implementation begins."
    )

    setup_prompt = """
Create a repository-native BATS (Behavior and Acceptance Test Specification) product package for this project.

Use a root AGENTS.md to govern implementation and testing. Create a canonical docs/product/ package containing:

- README.md as the specification entry point
- feature-manifest.json as the canonical feature catalog
- Individual behavior and acceptance contracts under features/
- IMPLEMENTATION_ROADMAP.md with dependency-complete vertical slices
- QA_ACCEPTANCE_MATRIX.md defining evidence required for implementation status
- DECISION_LOG.md for approved scope and contract changes

First inspect the existing repository, current implementation, documentation, and tests. Preserve valid existing work.

Discuss consequential or unclear product requirements with me before finalizing the package. Do not invent feature meanings, exclusions, dependencies, or acceptance rules when they require a product decision.

Make every feature contract implementation-ready by defining:

- User outcome and scope
- Required behavior
- Dependencies
- Data, permissions, and failure behavior
- Acceptance cases
- Required test tiers and evidence
- Explicit exclusions or deferred work

Validate the completed package for internal consistency, valid links, unique feature IDs, resolvable dependencies, roadmap coverage, and agreement between the manifest and individual feature contracts.

Do not begin feature implementation until the specification package is complete, internally consistent, validated, and approved by me.

At completion, report:

- Files created or changed
- Feature count and IDs
- Unresolved product decisions
- Validation results
- Recommended first dependency-complete implementation slice
"""
    add_code_block(doc, setup_prompt)

    doc.add_heading("How to use the prompt", level=1)
    how_to_numbering = create_decimal_numbering(doc)
    for item in (
        "Place the project in a repository and give Codex access to its current source and documentation.",
        "Paste the setup prompt once. Review the proposed features and answer any genuine product-decision questions.",
        "Approve the specification package before implementation begins.",
        "After each successful implementation slice, use a next-slice follow-up prompt instead of recreating the package.",
        "If a slice fails, use a repair prompt and do not advance until its required acceptance cases pass.",
    ):
        add_numbered(doc, item, num_id=how_to_numbering)

    add_callout(
        doc,
        "Practical rule",
        "Create the package once, maintain it as the source of truth, and implement one dependency-complete vertical slice at a time.",
        fill=LIGHT_BLUE,
    )

    doc.add_heading("Quick reference", level=1)
    rows = [
        ("Starting a new project", "Use the BATS setup prompt once."),
        ("Package approved", "Implement the first dependency-complete roadmap slice."),
        ("Slice completed successfully", "Use the reusable next-slice follow-up prompt."),
        ("Slice incomplete or failing", "Repair and verify it; do not advance."),
        ("Feature shown as Partial", "Trust only the tested subset; do not claim the complete contract works."),
    ]
    table = doc.add_table(rows=1, cols=2)
    table.style = "Table Grid"
    header = table.rows[0]
    set_repeat_table_header(header)
    for idx, value in enumerate(("Situation", "Action")):
        cell = header.cells[idx]
        set_cell_shading(cell, LIGHT_BLUE)
        p = cell.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        set_run_font(p.add_run(value), size=10, color=NAVY, bold=True)
    for situation, action in rows:
        cells = table.add_row().cells
        for idx, value in enumerate((situation, action)):
            p = cells[idx].paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            p.alignment = WD_ALIGN_PARAGRAPH.LEFT
            set_run_font(p.add_run(value), size=9.5)
    set_table_geometry(table, [3000, 6360], indent_dxa=120)
    set_table_borders(table)

    follow_up_heading = doc.add_heading("Reusable next-slice follow-up prompt", level=1)
    follow_up_heading.paragraph_format.page_break_before = True
    paragraph = doc.add_paragraph()
    paragraph.add_run(
        "Use this after a slice finishes and produces saved QA evidence. It verifies the previous work before advancing."
    )

    follow_up = """
Continue with exactly one more dependency-complete vertical slice.

First inspect the previous slice, its current source, and its saved QA evidence. Do not trust the previous summary without verification.

If any previous acceptance case, regression test, documentation update, or required gate is missing or failing, fix and verify that work before starting another slice.

If the previous slice genuinely passed:

1. Read AGENTS.md and the current docs/product/ package.
2. Find the next unfinished dependency-complete vertical slice in IMPLEMENTATION_ROADMAP.md.
3. Read every individual feature specification and dependency for that slice.
4. Inspect the current implementation and saved QA evidence.
5. State the falsifiable hypothesis, frozen inputs, baseline, acceptance cases, test tiers, measurable gates, and rollback target.
6. Implement the complete slice.
7. Run the required tests and quality gates.
8. Fix failures and rerun the affected gates.
9. Save evidence under qa/runs/<run-id>/.
10. Update catalog status only when its documented evidence requirements genuinely pass.

Do not stop after producing only a plan or audit. Implement and verify the slice.

Do not begin a third slice during this turn.

At completion, report:

- Features addressed
- What was implemented
- Files and migrations changed
- Tests and exact results
- QA evidence location
- Honest feature statuses
- Remaining risks or blockers
- Rollback target
- Recommended next slice
"""
    add_code_block(doc, follow_up)

    doc.core_properties.title = "BATS Product Specification Package Guide"
    doc.core_properties.subject = "Reusable Codex product specification and implementation workflow"
    doc.core_properties.author = "OpenAI Codex"
    doc.core_properties.keywords = "BATS, AGENTS.md, Codex, product specification, acceptance tests"

    doc.save(OUTPUT)
    print(OUTPUT)


if __name__ == "__main__":
    build_document()
