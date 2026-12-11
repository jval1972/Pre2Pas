unit timer;

interface

type
  PProcedure = procedure;

procedure pStopTimer(const ev: LongWord);

function pStartTimer(const proc: PProcedure; const msecs: integer): LongWord;

implementation

uses
  MMSystem;

type
  eventinfo_t = record
    proc: PProcedure;
    event: LongWord;
  end;
  eventinfo_p = ^eventinfo_t;

const
  MAX_EVENTS = 16;

var
  events: array[0..MAX_EVENTS - 1] of eventinfo_t;
  numevents: Integer = 0;

procedure TimerHandler(uTimerID, uMsg: LongWord; dwUser, dw1, dw2: LongWord); stdcall;
var
  i: Integer;
begin
  if uTimerID = 0 then
    Exit;

  for i := 0 to MAX_EVENTS - 1 do
    if events[i].event = uTimerID then
    begin
      events[i].proc;
      Exit;
    end;
end;

procedure pStopTimer(const ev: LongWord);
var
  i: Integer;
begin
  timeKillEvent(ev);

  for i := 0 to MAX_EVENTS - 1 do
    if events[i].event = ev then
      events[i].event := 0;
end;

function pStartTimer(const proc: PProcedure; const msecs: integer): LongWord;
var
  i: Integer;
begin
  for i := 0 to MAX_EVENTS - 1 do
    if events[i].event = 0 then
    begin
      events[i].proc := proc;
      Result := timeSetEvent(msecs, 0, TimerHandler, 0, TIME_PERIODIC);
      events[i].event := Result;
      Exit;
    end;

  Result := 0;
end;

end.

