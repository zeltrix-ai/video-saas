param(
    [Parameter(Mandatory = $true)]
    [string]$InputDocx,
    [Parameter(Mandatory = $true)]
    [string]$OutputJson
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem

function Get-NodeText {
    param(
        [System.Xml.XmlNode]$Node,
        [System.Xml.XmlNamespaceManager]$NamespaceManager
    )

    $parts = $Node.SelectNodes('.//w:t', $NamespaceManager) | ForEach-Object {
        $_.'#text'
    }
    return (($parts -join '') -replace '\s+', ' ').Trim()
}

$zip = [System.IO.Compression.ZipFile]::OpenRead($InputDocx)
try {
    $entry = $zip.GetEntry('word/document.xml')
    if (-not $entry) {
        throw 'word/document.xml was not found in the DOCX package.'
    }

    $reader = [System.IO.StreamReader]::new($entry.Open())
    try {
        [xml]$xml = $reader.ReadToEnd()
    }
    finally {
        $reader.Dispose()
    }

    $ns = [System.Xml.XmlNamespaceManager]::new($xml.NameTable)
    $ns.AddNamespace('w', 'http://schemas.openxmlformats.org/wordprocessingml/2006/main')

    $body = $xml.SelectSingleNode('//w:body', $ns)
    $recentParagraphs = [System.Collections.Generic.List[string]]::new()
    $tables = [System.Collections.Generic.List[object]]::new()
    $tableIndex = 0

    foreach ($child in $body.ChildNodes) {
        if ($child.LocalName -eq 'p') {
            $paragraphText = Get-NodeText -Node $child -NamespaceManager $ns
            if ($paragraphText) {
                $recentParagraphs.Add($paragraphText)
                if ($recentParagraphs.Count -gt 8) {
                    $recentParagraphs.RemoveAt(0)
                }
            }
            continue
        }

        if ($child.LocalName -ne 'tbl') {
            continue
        }

        $rows = [System.Collections.Generic.List[object]]::new()
        foreach ($row in $child.SelectNodes('./w:tr', $ns)) {
            $cells = @()
            foreach ($cell in $row.SelectNodes('./w:tc', $ns)) {
                $cells += Get-NodeText -Node $cell -NamespaceManager $ns
            }
            $rows.Add($cells)
        }

        $tables.Add([ordered]@{
            index = $tableIndex
            preceding_paragraphs = @($recentParagraphs)
            rows = @($rows)
        })
        $tableIndex++
    }

    $result = [ordered]@{
        source = (Resolve-Path -LiteralPath $InputDocx).Path
        table_count = $tables.Count
        tables = @($tables)
    }

    $result | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $OutputJson -Encoding utf8
}
finally {
    $zip.Dispose()
}
