param(
    [string]$TaskName = "TaskName",
    [string]$Distro = "Ubuntu",
    [string]$ProjectPath = "./",
    [string]$ScriptPath = "/home/job.sh",
    [string]$Time = "07:00",
    [ValidateSet("Weekly", "Tomorrow")]
    [string]$Schedule = "Weekly"
)

# 既存のタスクがあれば削除
Unregister-ScheduledTask -TaskName "$TaskName" -Confirm:$false -ErrorAction SilentlyContinue

# アクションの定義
$psCommand = "wsl -d $Distro -e bash -lc 'cd $ProjectPath; $ScriptPath'"
$action = New-ScheduledTaskAction -Execute "powershell.exe" `
    -Argument " -Command `"$psCommand`""

# トリガーの定義
if ($Schedule -eq "Weekly") {
    # 平日 $Time に実行
    $trigger = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Monday,Tuesday,Wednesday,Thursday,Friday -At $Time
    $description = "Run WSL job ($ScriptPath) weekly at $Time"
} else {
    # 明日の $Time に実行（1回のみ）
    $tomorrow = (Get-Date).AddDays(1).Date.Add([TimeSpan]::Parse($Time))
    $trigger = New-ScheduledTaskTrigger -Once -At $tomorrow
    $description = "Run WSL job ($ScriptPath) tomorrow at $Time"
}

# 実行条件（スリープ解除して実行したい場合は -WakeToRun を追加）
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries

# 登録（管理者権限で実行が必要）
Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Settings $settings -Description $description