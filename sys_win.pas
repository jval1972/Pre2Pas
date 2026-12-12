unit sys_win;

interface

uses
  Windows;

procedure ClearInterface(var Dest: IInterface);

function ShowMessageBox(lpText, lpCaption: string; uType: UINT): Integer;

implementation

procedure ClearInterface(var Dest: IInterface);
var
  P: Pointer;
begin
  if Dest <> nil then
  begin
    P := Pointer(Dest);
    Pointer(Dest) := nil;
    IInterface(P)._Release;
  end;
end;

function ShowMessageBox(lpText, lpCaption: string; uType: UINT): Integer;
begin
  Result := MessageBox(GetFocus, PChar(lpText), PChar(lpCaption), uType);
end;

end.
