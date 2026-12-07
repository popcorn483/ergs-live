' AI Dock launcher. A copy lives on your N: drive so the dock follows you to any school computer:
' if this computer doesn't have AI Dock yet, it copies it into your local AppData first.
Set fso = CreateObject("Scripting.FileSystemObject")
Set sh = CreateObject("WScript.Shell")
here = fso.GetParentFolderName(WScript.ScriptFullName)
localDir = sh.ExpandEnvironmentStrings("%LOCALAPPDATA%") & "\AIDock"
On Error Resume Next
If LCase(here) <> LCase(localDir) Then
  If Not fso.FolderExists(localDir) Then fso.CreateFolder localDir
  If Not fso.FileExists(localDir & "\AIDock.ps1") Then fso.CopyFile here & "\AIDock.ps1", localDir & "\", True
  If Not fso.FileExists(localDir & "\apps.json") Then fso.CopyFile here & "\apps.json", localDir & "\", True
  If Not fso.FileExists(localDir & "\Start-AIDock.vbs") Then fso.CopyFile here & "\Start-AIDock.vbs", localDir & "\", True
End If
On Error GoTo 0
If fso.FileExists(localDir & "\AIDock.ps1") Then
  sh.Run "powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & localDir & "\AIDock.ps1""", 0, False
End If
