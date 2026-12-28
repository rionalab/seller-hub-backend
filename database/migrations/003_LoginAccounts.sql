CREATE TABLE dbo.LoginAccounts (
    Id uniqueidentifier NOT NULL PRIMARY KEY DEFAULT NEWID(),
    Email nvarchar(254) NOT NULL UNIQUE,
    PasswordHash nvarchar(512) NOT NULL,
    IsSuperadmin bit NOT NULL DEFAULT 0,
    IsEnabled bit NOT NULL DEFAULT 1
);
CREATE TABLE dbo.LoginSessions (
    TokenHash binary(32) NOT NULL PRIMARY KEY,
    AccountId uniqueidentifier NOT NULL REFERENCES dbo.LoginAccounts(Id),
    ExpiresUtc datetime2 NOT NULL
);
