# Windows built-in recognizer for Service Desk push-to-talk.
# System.Speech ships with Windows PowerShell 5.1. No Python and no model download.
# Listens on 127.0.0.1 and speaks PARTIAL / FINAL lines to the game.
param(
    [Parameter(Mandatory = $true)][string]$PortFile
)

$ErrorActionPreference = "Stop"

function Write-Port([string]$text) {
    Set-Content -LiteralPath $PortFile -Value $text -Encoding ascii
}

try {
    Add-Type -AssemblyName System.Speech
} catch {
    Write-Port "UNAVAILABLE"
    exit 3
}

$engine = $null
try {
    $engine = New-Object System.Speech.Recognition.SpeechRecognitionEngine
    $engine.SetInputToDefaultAudioDevice()
} catch {
    Write-Port "UNAVAILABLE"
    exit 3
}

# Keyword boost for the lines the desk actually checks. Free dictation still loads when the OS has it.
$phrases = @(
    "thank you for contacting the service desk how can I help",
    "thank you for contacting northwave service desk how can I help",
    "thanks this is the service desk how can I help",
    "how can I help",
    "is there anything else I can help with",
    "anything else I can help with",
    "sorry could you repeat your name"
)
try {
    $choices = New-Object System.Speech.Recognition.Choices
    foreach ($phrase in $phrases) {
        [void]$choices.Add($phrase)
    }
    $builder = New-Object System.Speech.Recognition.GrammarBuilder
    $builder.Append($choices)
    $grammar = New-Object System.Speech.Recognition.Grammar($builder)
    $grammar.Priority = 127
    $engine.LoadGrammar($grammar)
} catch {
    # A keyword miss is not fatal. Dictation may still cover the line.
}

try {
    $dictation = New-Object System.Speech.Recognition.DictationGrammar
    $engine.LoadGrammar($dictation)
} catch {
    # Desktop dictation is not installed. The keyword grammar above still runs.
}

$state = [hashtable]::Synchronized(@{ partial = ""; final = "" })
Register-ObjectEvent -InputObject $engine -EventName SpeechHypothesized -MessageData $state -Action {
    $box = $Event.MessageData
    if ($EventArgs.Result -and $EventArgs.Result.Text) {
        $box.partial = [string]$EventArgs.Result.Text
    }
} | Out-Null
Register-ObjectEvent -InputObject $engine -EventName SpeechRecognized -MessageData $state -Action {
    $box = $Event.MessageData
    if ($EventArgs.Result -and $EventArgs.Result.Text) {
        $box.final = [string]$EventArgs.Result.Text
        $box.partial = [string]$EventArgs.Result.Text
    }
} | Out-Null

$listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, 0)
$listener.Start()
$port = ($listener.LocalEndpoint).Port
Write-Port ("PORT " + $port)

$client = $null
try {
    $listener.Server.ReceiveTimeout = 20000
    $client = $listener.AcceptTcpClient()
} catch {
    $listener.Stop()
    exit 0
}

$stream = $client.GetStream()
$reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::ASCII, $false, 1024, $true)
$writer = New-Object System.IO.StreamWriter($stream, [System.Text.Encoding]::ASCII, 1024, $true)
$writer.AutoFlush = $true
$writer.NewLine = "`n"

$listening = $false
$lastSent = ""
$deadline = (Get-Date).AddMinutes(30)

while ((Get-Date) -lt $deadline) {
    try {
        if ($stream.DataAvailable) {
            $line = $reader.ReadLine()
            if ($null -eq $line) { break }
            $line = $line.Trim()
            if ($line -eq "QUIT") { break }
            if ($line -eq "LISTEN") {
                $state.partial = ""
                $state.final = ""
                $lastSent = ""
                if (-not $listening) {
                    $engine.RecognizeAsync([System.Speech.Recognition.RecognizeMode]::Multiple)
                    $listening = $true
                }
            } elseif ($line -eq "END") {
                if ($listening) {
                    $engine.RecognizeAsyncStop()
                    $listening = $false
                }
                $waited = 0
                while ($waited -lt 8 -and [string]$state.final -eq "") {
                    Start-Sleep -Milliseconds 40
                    $waited++
                }
                $text = [string]$state.final
                if ($text -eq "") { $text = [string]$state.partial }
                $writer.WriteLine("FINAL`t" + $text.Trim())
                $state.partial = ""
                $state.final = ""
                $lastSent = ""
            }
        }
    } catch {
        break
    }
    if ($listening) {
        $partial = [string]$state.partial
        if ($partial -ne "" -and $partial -ne $lastSent) {
            $lastSent = $partial
            try { $writer.WriteLine("PARTIAL`t" + $partial.Trim()) } catch { break }
        }
    }
    Start-Sleep -Milliseconds 30
}

try { $engine.RecognizeAsyncCancel() } catch {}
$engine.Dispose()
$listener.Stop()
if ($client) { $client.Close() }
exit 0
