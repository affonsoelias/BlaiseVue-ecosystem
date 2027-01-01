unit MyPackage;

{$mode objfpc}{$H+}

interface

uses
  SysUtils;

function GetMyPackageVersion: string;
function GreetUser(const Name: string): string;

implementation

function GetMyPackageVersion: string;
begin
  Result := '1.0.0';
end;

function GreetUser(const Name: string): string;
begin
  Result := 'Hello, ' + Trim(Name) + '!';
end;

end.
