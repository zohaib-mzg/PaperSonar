param([string]$DataFolder = $env:PAPERSONAR_POWERBI_DATA)
$ErrorActionPreference = 'Stop'
if (!$DataFolder) { $DataFolder = Join-Path $PSScriptRoot 'Data' }
$DataFolder = [IO.Path]::GetFullPath($DataFolder)
$views = @('VW_TOPIC_GROWTH','VW_OUTPUT_COVERAGE','VW_CITATION_COHORTS','VW_TOPIC_INTERSECTIONS','VW_RESEARCH_COMMUNITY','VW_CATEGORY_LABEL','VW_RESEARCH_OUTPUT')
$missing = @($views | Where-Object { !(Test-Path -LiteralPath (Join-Path $DataFolder ($_.ToString() + '.csv'))) })
if ($missing.Count) { throw ('Add these complete Snowflake CSV exports to ' + $DataFolder + ': ' + ($missing -join ', ')) }
foreach ($name in @('Categories_A.csv','Categories_B.csv','Output_Type.csv','Publication_Year.csv','Snapshot_Date.csv','Source.csv')) {
 $target = Join-Path $DataFolder $name
 if (!(Test-Path -LiteralPath $target)) { Copy-Item -LiteralPath (Join-Path (Join-Path $PSScriptRoot 'Data') $name) -Destination $target }
}
$path = Join-Path $PSScriptRoot 'PaperSonar.SemanticModel\definition\expressions.tmdl'
$lines = [IO.File]::ReadAllLines($path)
if (!$lines[0].StartsWith('expression DataFolder = ')) { throw 'Unexpected DataFolder definition; no files changed.' }
$lines[0] = 'expression DataFolder = "' + $DataFolder.Replace('"','""') + '" meta [IsParameterQuery=true, Type="Text", IsParameterQueryRequired=true]'
[IO.File]::WriteAllLines($path, $lines, [Text.UTF8Encoding]::new($false))
Start-Process -FilePath (Join-Path $PSScriptRoot 'PaperSonar.pbip')
