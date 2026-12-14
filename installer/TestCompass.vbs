Set shell = CreateObject("WScript.Shell")
Set fs = CreateObject("Scripting.FileSystemObject")
root = fs.GetParentFolderName(WScript.ScriptFullName)
lang = "tr"
langFile = root & "\lang.txt"
If fs.FileExists(langFile) Then
  Set f = fs.OpenTextFile(langFile, 1)
  If Not f.AtEndOfStream Then lang = LCase(Trim(f.ReadLine))
  f.Close
End If
If lang <> "en" Then lang = "tr"
q = Chr(34)
cmd = q & root & "\R\bin\x64\Rscript.exe" & q & " --vanilla -e " & q & ".libPaths(.Library); testcompass::run_app(lang = '" & lang & "')" & q
shell.Run cmd, 0, False
