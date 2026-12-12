unit detect;

interface

function GetPrehistorik2Directory: string;

implementation

uses
  SysUtils,
  Classes,
  Registry,
  Windows;

const
  KEY_WOW64_64KEY = $100;
  KEY_WOW64_32KEY = $200;

function GetPrehistorik2Directory: string;
const
  APP_ID = '749140';
  GAME_FOLDER = 'Prehistorik 2';
var
  Reg: TRegistry;
  SteamPath, VdfPath, Line, LibPath, CandidatePath: string;
  VdfLines: TStringList;
  I, QuotePos1, QuotePos2: Integer;
begin
  Result := '';
  Reg := TRegistry.Create(KEY_READ or KEY_WOW64_64KEY);
  try
    // 1. Direct check via Windows Uninstall Registry Key
    Reg.RootKey := HKEY_LOCAL_MACHINE;
    if Reg.OpenKeyReadOnly('\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Steam App ' + APP_ID) then
    begin
      if Reg.ValueExists('InstallLocation') then
      begin
        CandidatePath := Reg.ReadString('InstallLocation');
        if DirectoryExists(CandidatePath) then
          if FileExists(IncludeTrailingPathDelimiter(CandidatePath) + 'ALLFONTS.SQZ') then
          begin
            Result := IncludeTrailingPathDelimiter(CandidatePath);
            Exit;
          end;
      end;
      Reg.CloseKey;
    end;

    // 2. Fallback: Find main Steam installation path
    SteamPath := '';
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKeyReadOnly('\Software\Valve\Steam') then
    begin
      if Reg.ValueExists('SteamPath') then
        SteamPath := StringReplace(Reg.ReadString('SteamPath'), '/', '\', [rfReplaceAll]);
      Reg.CloseKey;
    end;

    if SteamPath = '' then
    begin
      Reg.RootKey := HKEY_LOCAL_MACHINE;
      if Reg.OpenKeyReadOnly('\SOFTWARE\WOW6432Node\Valve\Steam') then
      begin
        if Reg.ValueExists('InstallPath') then
          SteamPath := Reg.ReadString('InstallPath');
        Reg.CloseKey;
      end;
    end;

    if SteamPath = '' then
      Exit;

    // Check default Steam library first
    CandidatePath := IncludeTrailingPathDelimiter(SteamPath) + 'steamapps\common\' + GAME_FOLDER;
    if DirectoryExists(CandidatePath) then
      if FileExists(IncludeTrailingPathDelimiter(CandidatePath) + 'ALLFONTS.SQZ') then
      begin
        Result := IncludeTrailingPathDelimiter(CandidatePath);
        Exit;
      end;

    // 3. Parse libraryfolders.vdf for secondary Steam libraries
    VdfPath := IncludeTrailingPathDelimiter(SteamPath) + 'steamapps\libraryfolders.vdf';
    if FileExists(VdfPath) then
    begin
      VdfLines := TStringList.Create;
      try
        VdfLines.LoadFromFile(VdfPath);
        for I := 0 to VdfLines.Count - 1 do
        begin
          Line := Trim(VdfLines[I]);
          // Look for lines formatted as: "path" "D:\\SteamLibrary"
          if Pos('"path"', LowerCase(Line)) = 1 then
          begin
            Delete(Line, 1, 6); // Remove "path"
            QuotePos1 := Pos('"', Line);
            if QuotePos1 > 0 then
            begin
              Delete(Line, 1, QuotePos1);
              QuotePos2 := Pos('"', Line);
              if QuotePos2 > 0 then
              begin
                LibPath := Copy(Line, 1, QuotePos2 - 1);
                // Unescape VDF double backslashes
                LibPath := StringReplace(LibPath, '\\', '\', [rfReplaceAll]);
                CandidatePath := IncludeTrailingPathDelimiter(LibPath) + 'steamapps\common\' + GAME_FOLDER;
                
                // Verify both the folder and appmanifest exist
                if DirectoryExists(CandidatePath) and 
                   FileExists(IncludeTrailingPathDelimiter(LibPath) + 'steamapps\appmanifest_' + APP_ID + '.acf') then
                  if FileExists(IncludeTrailingPathDelimiter(CandidatePath) + 'ALLFONTS.SQZ') then
                  begin
                    Result := IncludeTrailingPathDelimiter(CandidatePath);
                    Exit;
                  end;
              end;
            end;
          end;
        end;
      finally
        VdfLines.Free;
      end;
    end;
  finally
    Reg.Free;
  end;
end;

end.
