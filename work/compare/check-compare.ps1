# T1~T4 결과를 규칙대로 채점한다. 사용: .\check-compare.ps1 -Label qwen4
param([Parameter(Mandatory)][string]$Label)
$root = "D:\dev\project_agents\agents\work\compare"
$d = Join-Path $root $Label
function Read-J($p) { if (Test-Path $p) { try { Get-Content $p -Raw -Encoding utf8 | ConvertFrom-Json } catch { $null } } }
function Write-Check($name, $ok, $detail = "") { "{0}  {1}{2}" -f ($(if ($ok) { "PASS" } else { "FAIL" })), $name, $(if ($detail) { "  -> $detail" } else { "" }) }

"===== T1 items ====="
$j = Read-J "$d\t1.json"
if (-not $j) { "FAIL  no valid JSON" } else {
  $fields = 'effect,id,name,power,price,rarity,type'
  Write-Check "count 20" ($j.Count -eq 20) $j.Count
  Write-Check "exact fields" (@($j | ? { (($_.PSObject.Properties.Name | Sort-Object) -join ',') -ne $fields }).Count -eq 0)
  Write-Check "unique ids/names" ((($j.id | Sort-Object -Unique).Count -eq $j.Count) -and (($j.name | Sort-Object -Unique).Count -eq $j.Count))
  $rc = @{}; $j | Group-Object rarity | % { $rc[$_.Name] = $_.Count }
  Write-Check "rarity 8/6/4/2" ($rc.common -eq 8 -and $rc.rare -eq 6 -and $rc.epic -eq 4 -and $rc.legendary -eq 2) (($rc.GetEnumerator() | % { "$($_.Key)=$($_.Value)" }) -join ' ')
  $tc = $j | Group-Object type
  Write-Check "each type >= 3" (@($tc | ? Count -lt 3).Count -eq 0 -and $tc.Count -eq 4) (($tc | % { "$($_.Name)=$($_.Count)" }) -join ' ')
  $maxC = ($j | ? rarity -eq common | Measure-Object power -Maximum).Maximum; $minL = ($j | ? rarity -eq legendary | Measure-Object power -Minimum).Minimum
  Write-Check "legendary power > common" ($minL -gt $maxC) "maxCommon=$maxC minLegendary=$minL"
  Write-Check "legendary price >= 2000" (@($j | ? { $_.rarity -eq 'legendary' -and $_.price -lt 2000 }).Count -eq 0)
  Write-Check "ranges (power 1-100, price 10-5000)" (@($j | ? { $_.power -lt 1 -or $_.power -gt 100 -or $_.price -lt 10 -or $_.price -gt 5000 }).Count -eq 0)
}

"===== T2 enemies ====="
$e = Read-J "$d\t2.json"
if (-not $e) { "FAIL  no valid JSON" } else {
  Write-Check "count 10" ($e.Count -eq 10) $e.Count
  Write-Check "exact fields" (@($e | ? { (($_.PSObject.Properties.Name | Sort-Object) -join ',') -ne 'attack,exp,hp,id,name,speed,tier' }).Count -eq 0)
  Write-Check "unique ids/names" ((($e.id | Sort-Object -Unique).Count -eq $e.Count) -and (($e.name | Sort-Object -Unique).Count -eq $e.Count))
  $tiers = $e | Group-Object tier
  Write-Check "2 per tier 1-5" ($tiers.Count -eq 5 -and @($tiers | ? Count -ne 2).Count -eq 0 -and (($tiers.Name | Sort-Object) -join ',') -eq '1,2,3,4,5')
  $bad = @(); foreach ($a in $e) { foreach ($b in $e) { if ($a.tier -gt $b.tier -and ($a.hp -le $b.hp -or $a.attack -le $b.attack)) { $bad += "$($a.id)>$($b.id)" } } }
  Write-Check "higher tier => higher hp AND attack" ($bad.Count -eq 0) (($bad | Select-Object -First 5) -join ', ')
  $sp = @(); foreach ($g in $tiers) { $s = $g.Group.speed; if ($s.Count -eq 2 -and [math]::Abs($s[0] - $s[1]) -lt 0.999) { $sp += "tier$($g.Name)" } }
  Write-Check "speed gap >= 1.0 per tier" ($sp.Count -eq 0) ($sp -join ',')
  Write-Check "speed 0.5-3.0" (@($e | ? { $_.speed -lt 0.5 -or $_.speed -gt 3.0 }).Count -eq 0)
  $ex = @($e | ? { $_.exp -ne ([math]::Floor($_.hp / 10) + $_.attack) } | % { "$($_.id): exp=$($_.exp) expected=$([math]::Floor($_.hp / 10) + $_.attack)" })
  Write-Check "exp = floor(hp/10) + attack" ($ex.Count -eq 0) (($ex | Select-Object -First 4) -join '; ')
  Write-Check "ranges (hp 10-2000, attack 1-300)" (@($e | ? { $_.hp -lt 10 -or $_.hp -gt 2000 -or $_.attack -lt 1 -or $_.attack -gt 300 }).Count -eq 0)
}

"===== T3 findPath ====="
$md = if (Test-Path "$d\t3.md") { Get-Content "$d\t3.md" -Raw -Encoding utf8 } else { "" }
if ($md -match '(?s)```(?:ts|typescript)?\s*\r?\n(.*?)```') { $code = $Matches[1] } else { $code = $md }
$ts = "$d\t3_findPath.ts"
[IO.File]::WriteAllText($ts, $code, [Text.UTF8Encoding]::new($false))
node "$root\t3-test.mjs" $ts 2>&1

"===== T4 dialogue ====="
$l = Read-J "$d\t4.json"
if (-not $l) { "FAIL  no valid JSON" } else {
  Write-Check "count 10" ($l.Count -eq 10) $l.Count
  $long = @($l | ? { $_.Length -gt 40 } | % { "$($_.Length)자" })
  Write-Check "each <= 40 chars" ($long.Count -eq 0) ($long -join ',')
  Write-Check "no English letters" (@($l | ? { $_ -cmatch '[A-Za-z]' }).Count -eq 0)
  $i = 0; $l | % { $i++; "  {0,2}. {1}" -f $i, $_ }
}
