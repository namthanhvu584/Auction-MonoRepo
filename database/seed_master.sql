/* =============================================================================
   AuctionDB - Master Seed Script
   -----------------------------------------------------------------------------
   Seeds realistic master data into every application table:
     Roles, Users, Accounts, AuctionCategories, Auctions, AuctionAssets,
     AuctionDocuments, AuctionRounds, AuctionRoundPrices, Blogs,
     Notifications, Blacklists, Informations.

   Hangfire tables (Job, Counter, Hash, Set, List, State, Server, Schema,
   AggregatedCounter, JobParameter, JobQueue) are intentionally NOT touched.

   - Idempotent: deletes existing app data (child -> parent) then re-inserts
     with fixed GUIDs so foreign keys always line up.
   - Passwords are stored as lowercase SHA-256 hex (matches Sha256Hasher in the
     backend), so seeded accounts can log in.
        => Default password for EVERY seeded account: 123456

   Run:
     docker exec -i auction_db /opt/mssql-tools18/bin/sqlcmd \
       -S localhost -U sa -P 'YourStrong@Passw0rd' -C -d AuctionDB \
       -i /path/seed_master.sql
   ============================================================================= */

SET NOCOUNT ON;
SET XACT_ABORT ON;

USE AuctionDB;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    /* ---------------------------------------------------------------------
       0. Default password hash (SHA-256 hex, lowercase) for "123456"
       --------------------------------------------------------------------- */
    -- NOTE: the backend hashes UTF-8 bytes (Encoding.UTF8). A plain (non-N)
    -- varchar literal gives the same bytes for ASCII passwords, so the hash
    -- matches Sha256Hasher.ComputeSha256Hash. Do NOT use N'...' here.
    DECLARE @Pwd NVARCHAR(64) =
        LOWER(CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', CONVERT(VARBINARY(64), '123456')), 2));

    DECLARE @Now DATETIME2 = SYSUTCDATETIME();
    DECLARE @SystemGuid UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000';

    /* ---------------------------------------------------------------------
       1. Fixed GUIDs (so FKs are deterministic across re-runs)
       --------------------------------------------------------------------- */
    -- Users
    DECLARE @U_Admin      UNIQUEIDENTIFIER = '11111111-1111-1111-1111-111111111111';
    DECLARE @U_Director   UNIQUEIDENTIFIER = '22222222-2222-2222-2222-222222222222';
    DECLARE @U_Manager    UNIQUEIDENTIFIER = '33333333-3333-3333-3333-333333333333';
    DECLARE @U_Staff      UNIQUEIDENTIFIER = '99999999-9999-9999-9999-999999999999';
    DECLARE @U_Auct1      UNIQUEIDENTIFIER = '44444444-4444-4444-4444-444444444444';
    DECLARE @U_Auct2      UNIQUEIDENTIFIER = '55555555-5555-5555-5555-555555555555';
    DECLARE @U_Cust1      UNIQUEIDENTIFIER = '66666666-6666-6666-6666-666666666666';
    DECLARE @U_Cust2      UNIQUEIDENTIFIER = '77777777-7777-7777-7777-777777777777';
    DECLARE @U_Cust3      UNIQUEIDENTIFIER = '88888888-8888-8888-8888-888888888888';

    -- Accounts
    DECLARE @A_Admin      UNIQUEIDENTIFIER = 'a1111111-1111-1111-1111-111111111111';
    DECLARE @A_Director   UNIQUEIDENTIFIER = 'a2222222-2222-2222-2222-222222222222';
    DECLARE @A_Manager    UNIQUEIDENTIFIER = 'a3333333-3333-3333-3333-333333333333';
    DECLARE @A_Staff      UNIQUEIDENTIFIER = 'a9999999-9999-9999-9999-999999999999';
    DECLARE @A_Auct1      UNIQUEIDENTIFIER = 'a4444444-4444-4444-4444-444444444444';
    DECLARE @A_Auct2      UNIQUEIDENTIFIER = 'a5555555-5555-5555-5555-555555555555';
    DECLARE @A_Cust1      UNIQUEIDENTIFIER = 'a6666666-6666-6666-6666-666666666666';
    DECLARE @A_Cust2      UNIQUEIDENTIFIER = 'a7777777-7777-7777-7777-777777777777';
    DECLARE @A_Cust3      UNIQUEIDENTIFIER = 'a8888888-8888-8888-8888-888888888888';

    -- Auctions
    DECLARE @Au_1 UNIQUEIDENTIFIER = 'b1111111-0000-0000-0000-000000000001';
    DECLARE @Au_2 UNIQUEIDENTIFIER = 'b1111111-0000-0000-0000-000000000002';
    DECLARE @Au_3 UNIQUEIDENTIFIER = 'b1111111-0000-0000-0000-000000000003';

    -- Auction Assets
    DECLARE @As_1 UNIQUEIDENTIFIER = 'c1111111-0000-0000-0000-000000000001';
    DECLARE @As_2 UNIQUEIDENTIFIER = 'c1111111-0000-0000-0000-000000000002';
    DECLARE @As_3 UNIQUEIDENTIFIER = 'c1111111-0000-0000-0000-000000000003';
    DECLARE @As_4 UNIQUEIDENTIFIER = 'c1111111-0000-0000-0000-000000000004';

    -- Auction Rounds
    DECLARE @Rd_1 UNIQUEIDENTIFIER = 'd1111111-0000-0000-0000-000000000001';
    DECLARE @Rd_2 UNIQUEIDENTIFIER = 'd1111111-0000-0000-0000-000000000002';
    DECLARE @Rd_3 UNIQUEIDENTIFIER = 'd1111111-0000-0000-0000-000000000003';

    /* ---------------------------------------------------------------------
       2. Clean existing application data (child -> parent order)
       --------------------------------------------------------------------- */
    DELETE FROM AuctionRoundPrices;
    DELETE FROM AuctionRounds;
    DELETE FROM AuctionDocuments;
    DELETE FROM AuctionAssets;
    DELETE FROM Notifications;
    DELETE FROM Blacklists;
    DELETE FROM Blogs;
    DELETE FROM Informations;
    DELETE FROM Auctions;
    DELETE FROM Accounts;
    DELETE FROM Users;
    DELETE FROM AuctionCategories;
    -- Roles are reference data; reset and reseed deterministically.
    DELETE FROM Roles;

    /* ---------------------------------------------------------------------
       3. Roles  (identity column -> explicit ids)
       --------------------------------------------------------------------- */
    SET IDENTITY_INSERT Roles ON;
    -- RoleId 6 = Staff: required by FE routing (USER_ROLES.STAFF = "Staff") and
    -- by backend logic that checks userRoleId == 6 (AuctionAssetsImplement).
    INSERT INTO Roles (RoleId, RoleName) VALUES
        (1, N'Admin'),
        (2, N'Director'),
        (3, N'Manager'),
        (4, N'Auctioneer'),
        (5, N'Customer'),
        (6, N'Staff');
    SET IDENTITY_INSERT Roles OFF;

    /* ---------------------------------------------------------------------
       4. Users
       --------------------------------------------------------------------- */
    INSERT INTO Users
        (Id, Name, CitizenIdentification, BirthDay, Gender, Nationality,
         OriginLocation, RecentLocation, IssueDate, IssueBy, ValidDate,
         CreatedAt, CreatedBy, UpdatedAt, UpdatedBy)
    VALUES
        (@U_Admin,    N'Nguyễn Văn Quản Trị', N'001090000001', '1985-01-15', 1, N'Việt Nam',
         N'Hà Nội', N'Hà Nội', '2021-01-10', N'Cục CSQLHC về TTXH', '2041-01-10', @Now, @SystemGuid, @Now, @SystemGuid),
        (@U_Director,  N'Trần Thị Giám Đốc',  N'001090000002', '1980-03-22', 0, N'Việt Nam',
         N'Hải Phòng', N'Hà Nội', '2021-02-12', N'Cục CSQLHC về TTXH', '2041-02-12', @Now, @SystemGuid, @Now, @SystemGuid),
        (@U_Manager,   N'Lê Văn Quản Lý',     N'001090000003', '1988-07-09', 1, N'Việt Nam',
         N'Nam Định', N'Hà Nội', '2021-03-14', N'Cục CSQLHC về TTXH', '2041-03-14', @Now, @SystemGuid, @Now, @SystemGuid),
        (@U_Staff,     N'Ngô Thị Nhân Viên',  N'001090000009', '1996-04-04', 0, N'Việt Nam',
         N'Vĩnh Phúc', N'Hà Nội', '2022-03-15', N'Cục CSQLHC về TTXH', '2042-03-15', @Now, @SystemGuid, @Now, @SystemGuid),
        (@U_Auct1,     N'Phạm Văn Đấu Giá',   N'001090000004', '1990-11-30', 1, N'Việt Nam',
         N'Thái Bình', N'Hà Nội', '2021-04-16', N'Cục CSQLHC về TTXH', '2041-04-16', @Now, @SystemGuid, @Now, @SystemGuid),
        (@U_Auct2,     N'Đỗ Thị Đấu Giá',     N'001090000005', '1992-05-18', 0, N'Việt Nam',
         N'Ninh Bình', N'Hà Nội', '2021-05-18', N'Cục CSQLHC về TTXH', '2041-05-18', @Now, @SystemGuid, @Now, @SystemGuid),
        (@U_Cust1,     N'Hoàng Văn An',       N'001090000006', '1995-09-02', 1, N'Việt Nam',
         N'Bắc Ninh', N'Hà Nội', '2022-06-20', N'Cục CSQLHC về TTXH', '2042-06-20', @Now, @SystemGuid, @Now, @SystemGuid),
        (@U_Cust2,     N'Vũ Thị Bình',        N'001090000007', '1993-12-25', 0, N'Việt Nam',
         N'Hưng Yên', N'Hà Nội', '2022-07-22', N'Cục CSQLHC về TTXH', '2042-07-22', @Now, @SystemGuid, @Now, @SystemGuid),
        (@U_Cust3,     N'Bùi Văn Cường',      N'001090000008', '1991-08-08', 1, N'Việt Nam',
         N'Hà Nam', N'Hà Nội', '2022-08-24', N'Cục CSQLHC về TTXH', '2042-08-24', @Now, @SystemGuid, @Now, @SystemGuid);

    /* ---------------------------------------------------------------------
       5. Accounts  (one per user; password = 123456)
       --------------------------------------------------------------------- */
    INSERT INTO Accounts
        (AccountId, UserId, RoleId, Email, Password, PhoneNumber, IsActive,
         CreatedAt, CreatedBy, UpdatedAt, UpdatedBy)
    VALUES
        (@A_Admin,    @U_Admin,    1, N'admin@auction.vn',      @Pwd, N'0901000001', 1, @Now, @SystemGuid, @Now, @SystemGuid),
        (@A_Director, @U_Director, 2, N'director@auction.vn',   @Pwd, N'0901000002', 1, @Now, @SystemGuid, @Now, @SystemGuid),
        (@A_Manager,  @U_Manager,  3, N'manager@auction.vn',    @Pwd, N'0901000003', 1, @Now, @SystemGuid, @Now, @SystemGuid),
        (@A_Staff,    @U_Staff,    6, N'staff@auction.vn',      @Pwd, N'0901000009', 1, @Now, @SystemGuid, @Now, @SystemGuid),
        (@A_Auct1,    @U_Auct1,    4, N'auctioneer1@auction.vn',@Pwd, N'0901000004', 1, @Now, @SystemGuid, @Now, @SystemGuid),
        (@A_Auct2,    @U_Auct2,    4, N'auctioneer2@auction.vn',@Pwd, N'0901000005', 1, @Now, @SystemGuid, @Now, @SystemGuid),
        (@A_Cust1,    @U_Cust1,    5, N'customer1@auction.vn',  @Pwd, N'0901000006', 1, @Now, @SystemGuid, @Now, @SystemGuid),
        (@A_Cust2,    @U_Cust2,    5, N'customer2@auction.vn',  @Pwd, N'0901000007', 1, @Now, @SystemGuid, @Now, @SystemGuid),
        (@A_Cust3,    @U_Cust3,    5, N'customer3@auction.vn',  @Pwd, N'0901000008', 0, @Now, @SystemGuid, @Now, @SystemGuid);

    /* ---------------------------------------------------------------------
       6. Auction Categories  (identity int)
       --------------------------------------------------------------------- */
    SET IDENTITY_INSERT AuctionCategories ON;
    INSERT INTO AuctionCategories (CategoryId, CategoryName) VALUES
        (1, N'Quyền sử dụng đất'),
        (2, N'Phương tiện - Xe cộ'),
        (3, N'Tài sản thanh lý'),
        (4, N'Máy móc - Thiết bị'),
        (5, N'Vật phẩm khác');
    SET IDENTITY_INSERT AuctionCategories OFF;

    /* ---------------------------------------------------------------------
       7. Auctions
         Status: 0=Nháp/Chờ duyệt, 1=Đang diễn ra, 2=Hoàn thành, 3=Đã hủy
       --------------------------------------------------------------------- */
    INSERT INTO Auctions
        (AuctionId, AuctionName, AuctionDescription, AuctionRules, QRLink,
         CategoryId, NumberRoundMax, Status, Auctioneer,
         RegisterOpenDate, RegisterEndDate, AuctionStartDate, AuctionEndDate,
         PriceMin, PriceMax, Updateable, ManagerInCharge, StaffInCharge,
         AuctionMap, AuctionPlanningMap, legalDocumentUrls, WinnerData,
         CancelReason, CancelReasonFile, RejectReason,
         CreatedAt, CreatedBy, UpdatedAt, UpdatedBy)
    VALUES
        (@Au_1,
         N'Đấu giá quyền sử dụng đất khu dân cư Mỹ Đình',
         N'Đấu giá 02 lô đất ở tại khu dân cư mới phường Mỹ Đình, Nam Từ Liêm, Hà Nội.',
         N'Đấu giá theo phương thức trả giá lên, bước giá 50 triệu đồng.',
         N'https://auction.vn/qr/au-1', 1, 3, 1, @U_Auct1,
         DATEADD(DAY,-20,@Now), DATEADD(DAY,-5,@Now), DATEADD(DAY,-2,@Now), DATEADD(DAY,5,@Now),
         2000000000, 5000000000, 0, N'Lê Văn Quản Lý', N'Phạm Văn Đấu Giá',
         NULL, NULL, N'https://auction.vn/docs/au-1-legal.pdf', NULL,
         NULL, NULL, NULL,
         @Now, @U_Manager, @Now, @U_Manager),

        (@Au_2,
         N'Đấu giá xe ô tô công vụ thanh lý',
         N'Thanh lý 03 xe ô tô công vụ đã qua sử dụng của cơ quan nhà nước.',
         N'Đấu giá trực tiếp bằng lời nói, bước giá 5 triệu đồng.',
         N'https://auction.vn/qr/au-2', 2, 2, 2, @U_Auct2,
         DATEADD(DAY,-40,@Now), DATEADD(DAY,-30,@Now), DATEADD(DAY,-25,@Now), DATEADD(DAY,-24,@Now),
         200000000, 600000000, 0, N'Lê Văn Quản Lý', N'Đỗ Thị Đấu Giá',
         NULL, NULL, N'https://auction.vn/docs/au-2-legal.pdf',
         N'{"winnerName":"Hoàng Văn An","price":520000000}',
         NULL, NULL, NULL,
         @Now, @U_Manager, @Now, @U_Manager),

        (@Au_3,
         N'Đấu giá máy móc thiết bị nhà xưởng',
         N'Đấu giá dây chuyền máy móc sản xuất đã qua sử dụng.',
         N'Đấu giá theo phương thức bỏ phiếu kín, bước giá 10 triệu đồng.',
         N'https://auction.vn/qr/au-3', 4, 2, 0, NULL,
         DATEADD(DAY,5,@Now), DATEADD(DAY,15,@Now), DATEADD(DAY,20,@Now), DATEADD(DAY,21,@Now),
         500000000, 1500000000, 1, NULL, NULL,
         NULL, NULL, NULL, NULL,
         NULL, NULL, NULL,
         @Now, @U_Manager, @Now, @U_Manager);

    /* ---------------------------------------------------------------------
       8. Auction Assets
       --------------------------------------------------------------------- */
    INSERT INTO AuctionAssets
        (AuctionAssetsId, AuctionId, TagName, Description, Unit,
         StartingPrice, Deposit, RegistrationFee,
         CreatedAt, CreatedBy, UpdatedAt, UpdatedBy)
    VALUES
        (@As_1, @Au_1, N'LÔ-A01', N'Lô đất ở số A01, diện tích 100m², mặt đường 12m.', N'm²',
         2500000000, 250000000, 500000, @Now, @U_Manager, @Now, @U_Manager),
        (@As_2, @Au_1, N'LÔ-A02', N'Lô đất ở số A02, diện tích 120m², lô góc.', N'm²',
         3000000000, 300000000, 500000, @Now, @U_Manager, @Now, @U_Manager),
        (@As_3, @Au_2, N'XE-01',  N'Xe Toyota Camry 2015, biển xanh, đã qua sử dụng.', N'chiếc',
         400000000, 40000000, 200000, @Now, @U_Manager, @Now, @U_Manager),
        (@As_4, @Au_3, N'MÁY-01', N'Dây chuyền máy ép nhựa công suất lớn.', N'bộ',
         800000000, 80000000, 300000, @Now, @U_Manager, @Now, @U_Manager);

    /* ---------------------------------------------------------------------
       9. Auction Documents  (registrations / tickets)
         StatusTicket : 0=Chờ, 1=Đã ký, 2=Hợp lệ
         StatusDeposit: 0=Chưa nộp, 1=Đã nộp, 2=Đã xác nhận
         StatusRefund : 0=Không hoàn, 1=Yêu cầu hoàn, 2=Đã duyệt, 3=Từ chối
       --------------------------------------------------------------------- */
    INSERT INTO AuctionDocuments
        (AuctionDocumentsId, AuctionAssetId, UserId,
         StatusTicket, StatusDeposit, StatusRefund, NumericalOrder, IsAttended,
         BankAccount, BankAccountNumber, BankBranch,
         CreateAtTicket, UpdateAtTicket, CreateByTicket, CreateAtDeposit,
         Note, NoteReviewRefund, RefundProof, RefundReason)
    VALUES
        (NEWID(), @As_1, @U_Cust1, 2, 2, 0, 1, 1,
         N'Hoàng Văn An', N'0123456789', N'Vietcombank - CN Hà Nội',
         DATEADD(DAY,-10,@Now), DATEADD(DAY,-9,@Now), @U_Cust1, DATEADD(DAY,-9,@Now),
         N'Hồ sơ hợp lệ', NULL, NULL, NULL),
        (NEWID(), @As_1, @U_Cust2, 2, 2, 0, 2, 1,
         N'Vũ Thị Bình', N'0987654321', N'BIDV - CN Cầu Giấy',
         DATEADD(DAY,-10,@Now), DATEADD(DAY,-9,@Now), @U_Cust2, DATEADD(DAY,-9,@Now),
         N'Hồ sơ hợp lệ', NULL, NULL, NULL),
        (NEWID(), @As_2, @U_Cust3, 1, 1, 1, NULL, 0,
         N'Bùi Văn Cường', N'0111222333', N'Techcombank - CN Đống Đa',
         DATEADD(DAY,-8,@Now), DATEADD(DAY,-7,@Now), @U_Cust3, DATEADD(DAY,-7,@Now),
         N'Đang chờ xác nhận đặt cọc', N'Yêu cầu hoàn cọc do bận đột xuất', NULL, N'Không thể tham dự'),
        (NEWID(), @As_3, @U_Cust1, 2, 2, 2, 1, 1,
         N'Hoàng Văn An', N'0123456789', N'Vietcombank - CN Hà Nội',
         DATEADD(DAY,-28,@Now), DATEADD(DAY,-27,@Now), @U_Cust1, DATEADD(DAY,-27,@Now),
         N'Khách hàng trúng đấu giá', N'Đã hoàn cọc cho người không trúng', N'https://auction.vn/proof/refund-1.pdf', NULL);

    /* ---------------------------------------------------------------------
       10. Auction Rounds
          Status: 0=Chưa bắt đầu, 1=Đang diễn ra, 2=Kết thúc
       --------------------------------------------------------------------- */
    INSERT INTO AuctionRounds
        (AuctionRoundId, AuctionId, RoundNumber, Status,
         PriceMin, PriceMax, TotalPriceMax, CreatedAt, CreatedBy)
    VALUES
        (@Rd_1, @Au_1, 1, 2, 2500000000, 3200000000, 3200000000, @Now, @U_Auct1),
        (@Rd_2, @Au_1, 2, 1, 3200000000, NULL,       NULL,       @Now, @U_Auct1),
        (@Rd_3, @Au_2, 1, 2, 400000000,  520000000,  520000000,  @Now, @U_Auct2);

    /* ---------------------------------------------------------------------
       11. Auction Round Prices  (bids)
       --------------------------------------------------------------------- */
    INSERT INTO AuctionRoundPrices
        (AuctionRoundPriceId, AuctionRoundId, UserName, CitizenIdentification,
         RecentLocation, TagName, AuctionPrice, FlagWinner, CreatedAt, CreatedBy)
    VALUES
        (NEWID(), @Rd_1, N'Hoàng Văn An', N'001090000006', N'Hà Nội', N'LÔ-A01', 2700000000, 0, @Now, @U_Auct1),
        (NEWID(), @Rd_1, N'Vũ Thị Bình',  N'001090000007', N'Hà Nội', N'LÔ-A01', 3200000000, 1, @Now, @U_Auct1),
        (NEWID(), @Rd_2, N'Hoàng Văn An', N'001090000006', N'Hà Nội', N'LÔ-A01', 3300000000, 0, @Now, @U_Auct1),
        (NEWID(), @Rd_3, N'Hoàng Văn An', N'001090000006', N'Hà Nội', N'XE-01',  480000000,  0, @Now, @U_Auct2),
        (NEWID(), @Rd_3, N'Bùi Văn Cường',N'001090000008', N'Hà Nội', N'XE-01',  520000000,  1, @Now, @U_Auct2);

    /* ---------------------------------------------------------------------
       12. Blogs
          Status: 0=Nháp, 1=Đã đăng, 2=Ẩn
       --------------------------------------------------------------------- */
    INSERT INTO Blogs
        (BlogId, Title, Content, ThumbnailUrl, Status, Note,
         CreatedAt, CreatedBy, UpdatedAt, UpdatedBy)
    VALUES
        (NEWID(), N'Hướng dẫn tham gia đấu giá trực tuyến',
         N'<p>Bài viết hướng dẫn chi tiết các bước đăng ký và tham gia đấu giá...</p>',
         N'https://auction.vn/img/blog-1.jpg', 1, NULL, @Now, @U_Manager, @Now, @U_Manager),
        (NEWID(), N'Quy định mới về đấu giá tài sản công',
         N'<p>Cập nhật những thay đổi quan trọng trong quy định đấu giá năm 2026...</p>',
         N'https://auction.vn/img/blog-2.jpg', 1, N'Bài nổi bật', @Now, @U_Director, @Now, @U_Director),
        (NEWID(), N'Lưu ý khi đặt cọc tham gia đấu giá',
         N'<p>Những điều cần biết về quy trình đặt cọc và hoàn cọc...</p>',
         N'https://auction.vn/img/blog-3.jpg', 0, N'Đang soạn thảo', @Now, @U_Manager, NULL, NULL);

    /* ---------------------------------------------------------------------
       13. Notifications
          NotificationType: 0=Hệ thống, 1=Hoàn cọc, 2=Đấu giá, 3=Hồ sơ
       --------------------------------------------------------------------- */
    INSERT INTO Notifications
        (NotificationId, UserId, Message, NotificationType, IsRead, UrlAction, SentAt, UpdatedAt)
    VALUES
        (NEWID(), @U_Cust1, N'Hồ sơ tham gia đấu giá lô đất A01 đã được duyệt.', 3, 1, N'/customer/documents', @Now, @Now),
        (NEWID(), @U_Cust2, N'Bạn đã đặt cọc thành công cho lô đất A01.', 2, 0, N'/customer/documents', @Now, @Now),
        (NEWID(), @U_Cust3, N'Yêu cầu hoàn cọc của bạn đang được xử lý.', 1, 0, N'/customer/refund', @Now, @Now),
        (NEWID(), @U_Cust1, N'Chúc mừng! Bạn đã trúng đấu giá xe Toyota Camry 2015.', 2, 0, N'/customer/won', @Now, @Now),
        (NEWID(), @U_Auct1, N'Bạn được phân công làm đấu giá viên cho phiên đấu giá Mỹ Đình.', 0, 1, N'/auctioneer/assigned', @Now, @Now);

    /* ---------------------------------------------------------------------
       14. Blacklists
       --------------------------------------------------------------------- */
    INSERT INTO Blacklists
        (BlackListId, UserId, AccountId, Reason, CreatedAt, CreatedBy)
    VALUES
        (NEWID(), @U_Cust3, @A_Cust3,
         N'Trúng đấu giá nhưng không hoàn thành nghĩa vụ thanh toán.',
         @Now, @U_Director);

    /* ---------------------------------------------------------------------
       15. Informations  (company / org profile)
       --------------------------------------------------------------------- */
    INSERT INTO Informations
        (InformationId, CompanyName, Address, Phone, TaxCode, Description, Logo,
         CreatedAt, CreatedBy, UpdatedAt, UpdatedBy)
    VALUES
        (NEWID(),
         N'Công ty Đấu giá Hợp danh Minh Quang',
         N'Số 1 Đại Cồ Việt, Hai Bà Trưng, Hà Nội',
         N'02438680000', N'0101234567',
         N'Tổ chức đấu giá tài sản chuyên nghiệp, uy tín hàng đầu Việt Nam.',
         N'https://auction.vn/img/logo.png',
         @Now, @U_Admin, @Now, @U_Admin);

    COMMIT TRANSACTION;

    /* ---------------------------------------------------------------------
       Summary
       --------------------------------------------------------------------- */
    PRINT '==================== SEED COMPLETED ====================';
    SELECT 'Roles'              AS TableName, COUNT(*) AS [Rows] FROM Roles
    UNION ALL SELECT 'Users',              COUNT(*) FROM Users
    UNION ALL SELECT 'Accounts',           COUNT(*) FROM Accounts
    UNION ALL SELECT 'AuctionCategories',  COUNT(*) FROM AuctionCategories
    UNION ALL SELECT 'Auctions',           COUNT(*) FROM Auctions
    UNION ALL SELECT 'AuctionAssets',      COUNT(*) FROM AuctionAssets
    UNION ALL SELECT 'AuctionDocuments',   COUNT(*) FROM AuctionDocuments
    UNION ALL SELECT 'AuctionRounds',      COUNT(*) FROM AuctionRounds
    UNION ALL SELECT 'AuctionRoundPrices', COUNT(*) FROM AuctionRoundPrices
    UNION ALL SELECT 'Blogs',              COUNT(*) FROM Blogs
    UNION ALL SELECT 'Notifications',      COUNT(*) FROM Notifications
    UNION ALL SELECT 'Blacklists',         COUNT(*) FROM Blacklists
    UNION ALL SELECT 'Informations',       COUNT(*) FROM Informations;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT '!!!!!!!!!!!!!!!! SEED FAILED !!!!!!!!!!!!!!!!';
    PRINT ERROR_MESSAGE();
    THROW;
END CATCH;
GO
