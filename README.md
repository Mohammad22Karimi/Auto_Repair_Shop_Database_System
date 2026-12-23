# سیستم پایگاه داده تعمیرگاه خودرو (`Auto Repair Shop Database System`)

پروژه عملی پایگاه داده با **`PostgreSQL 15+`** مطابق مستند درس (`پروژه دوم.pdf`). ساختار مخزن برای همکاری دو نفره طراحی شده و در عین حال دو فایل تحویلی `sql/project.sql` و `sql/tests.sql` کاملاً مستقل (`standalone`) باقی می‌مانند.

---

## ساختار پوشه‌ها

```text
Auto_Repair_Shop_Database_System/
├── .gitignore                 # نادیده گرفتن فایل‌های dump، log، env و فایل‌های موقت سیستم‌عامل/IDE
├── README.md                  # راهنمای راه‌اندازی، اجرا و تقسیم کار تیم دو نفره
├── پروژه دوم.pdf              # مستند اصلی مشخصات پروژه
├── sql/
│   ├── project.sql            # اسکریپت مستقل و idempotent شامل جداول، تریگرها، ویوها و داده‌های اولیه
│   └── tests.sql              # ۱۰ کوئری الزامی، تست محدودیت‌ها و ۵ تست امتیازی
├── docs/
│   ├── schema.md              # نمودار ER، فرهنگ داده‌ها، محدودیت‌ها و مستندات تریگرها
│   ├── guide.html             # صفحه راهنمای تعاملی پروژه (تک‌فایل فارسی RTL، قابل اجرای آفلاین)
│   └── git-workflow.md        # راهنمای گام‌به‌گام گیتهاب و تقسیم کامیت‌های تیم دو نفره
└── scripts/
    ├── run.ps1                # اسکریپت اجرای خودکار در ویندوز (PowerShell)
    └── run.sh                 # اسکریپت اجرای خودکار در Linux/macOS (Bash)
```

---

## پیش‌نیازها

- **`PostgreSQL 15+`** (ابزار خط فرمان `psql`) **یا** **`Docker`** (برای اجرای سریع یک نمونه `postgres:16`)
- **`pgAdmin 4`** یا **`DBeaver`** (اختیاری، برای اجرای گرافیکی)

---

## راهنمای راه‌اندازی و اجرا

### روش ۱: اجرای محلی با `psql`

```bash
# ۱. ساخت دیتابیس خالی
createdb -U postgres auto_repair_shop

# ۲. ساخت جداول، تریگرها، ویوها و درج داده‌های اولیه (idempotent و قابل اجرای مجدد)
psql -U postgres -d auto_repair_shop -v ON_ERROR_STOP=1 -f sql/project.sql

# ۳. اجرای کوئری‌ها و تست‌ها
psql -U postgres -d auto_repair_shop -v ON_ERROR_STOP=1 -f sql/tests.sql
```

### روش ۲: اجرا در ویندوز با `PowerShell` (یا اسکریپت آماده)

```powershell
createdb -U postgres auto_repair_shop
.\scripts\run.ps1 -Database auto_repair_shop -User postgres
```

> روی `Linux` / `macOS` می‌توانید از اسکریپت `./scripts/run.sh` استفاده کنید (با متغیرهای محیطی اختیاری `DB_NAME`، `DB_USER`، `DB_HOST`، `DB_PORT` و فلگ `--skip-tests`).

### روش ۳: اجرای سریع با `Docker`

```bash
docker run --name auto-repair-pg -e POSTGRES_PASSWORD=postgres -e POSTGRES_DB=auto_repair_shop -p 5432:5432 -d postgres:16
psql "postgresql://postgres:postgres@localhost:5432/auto_repair_shop" -v ON_ERROR_STOP=1 -f sql/project.sql
psql "postgresql://postgres:postgres@localhost:5432/auto_repair_shop" -v ON_ERROR_STOP=1 -f sql/tests.sql
```

---

## نکته طراحی: تریگرها و داده‌های اولیه

در فایل `sql/project.sql`، تریگرها **پیش از** درج داده‌های اولیه جداول `repair_order`، `invoice` و `payment` نصب می‌شوند تا منطق خودکار پایگاه داده مستقیماً روی داده‌های اولیه نیز اعمال شود:

1. **مدیریت موجودی انبار (`part.stock_qty`):** مقادیر جدول ۳ مستند به‌عنوان **موجودی اولیه** درج می‌شوند. با درج ۱۰ سفارش تعمیر (`repair_order`)، تریگر `trg_manage_part_stock` به‌صورت خودکار تعداد مصرفی را کم می‌کند:
   - `Brake Pad Set`: `5 -> 4`
   - `Oil Filter`: `10 -> 7`
   - `AC Gas Can`: `3 -> 2` *(بحرانی: کمتر از ۳)*
   - `Spark Plug`: `20 -> 16`
   - `Car Battery`: `4 -> 3`
   - `Air Filter`: `15 -> 14`
   - `Cabin Filter`: `8 -> 7`
   - `Wiper Blade`: `25 -> 23`
   - `Timing Belt`: `2 -> 2` *(بدون مصرف، بحرانی: کمتر از ۳)*
   - `Fuel Pump`: `5 -> 5` *(بدون مصرف)*
2. **محاسبه خودکار مبلغ فاکتور (`invoice.total_amount`):** در دستورات `INSERT` داده‌های اولیه، ستون‌های `total_amount` و `status` وارد نمی‌شوند؛ تریگر `trg_invoice_before_insert` مبلغ کل را با فرمول `labor_cost + (part_qty * unit_price)` محاسبه کرده و وضعیت اولیه را روی `UNPAID` قرار می‌دهد که دقیقاً با جدول ۵ مستند مطابقت دارد.
3. **به‌روزرسانی خودکار وضعیت فاکتور (`invoice.status`):** با درج ۷ پرداخت (`payment`)، وضعیت فاکتورها به‌صورت خودکار به `PARTIAL` (فاکتورهای ۲ و ۸) یا `PAID` (فاکتورهای ۱، ۴، ۵، ۶ و ۷) تغییر می‌کند و فاکتور ۳ روی `UNPAID` باقی می‌ماند.

### نکات تطابق با مستند پروژه

- **پرمصرف‌ترین قطعه (کوئری ۳):** بر اساس `SUM(part_qty)` در جدول ۴، بیشترین تعداد مصرف مربوط به **`Spark Plug` (۴ عدد در ۱ سفارش)** است. اگر معیار «تعداد سفارش» باشد، **`Oil Filter`** در بیشترین سفارش (**۳ سفارش و مجموعاً ۳ عدد**) استفاده شده است.
- **ویوهای (`VIEW`) تعریف‌شده:**
  - `InvoiceSummary` *(مطابق نام دقیق مستند `PDF`)*: نمایش نام مشتری، شماره پلاک (`plate_no`)، مبلغ کل (`total_amount`)، مبلغ پرداخت‌شده (`paid_amount`)، مانده بدهی (`remaining_amount`) و وضعیت (`status`).
  - `v_critical_parts`: نمایش قطعات بحرانی با `stock_qty < 3` (پس از درج داده‌های اولیه: `AC Gas Can` و `Timing Belt`).

---

## تقسیم کار تیم دو نفره

| عضو | شرح مسئولیت‌ها | فایل‌های اصلی |
|---|---|---|
| **محمد کریمی (`Mohammad Karimi`)** | راه‌اندازی مخزن و `.gitignore`، طراحی جداول (`customer`، `vehicle`، `part`، `repair_order`، `invoice`، `payment`)، محدودیت‌های `DOMAIN` / `UNIQUE` / `FOREIGN KEY` (`ON DELETE RESTRICT` و `ON DELETE CASCADE`)، ایندکس‌ها، ویوها (`InvoiceSummary` و `v_critical_parts`)، مستندات نمودار `ER`، صفحه راهنمای HTML و راهنمای گیتهاب | `.gitignore`، `sql/project.sql` (بخش `DDL` و `VIEW`)، `docs/schema.md`، `docs/guide.html`، `docs/git-workflow.md` |
| **معصومه براتی (`Masoumeh Barati`)** | پیاده‌سازی تریگرها (مدیریت موجودی انبار، محاسبه خودکار و قفل `UPDATE` مبلغ فاکتور، اعتبارسنجی پرداخت و همگام‌سازی وضعیت)، درج داده‌های اولیه دقیق مستند، بازنشانی `sequence`ها، مجموعه تست‌ها، اسکریپت‌های اجرا و نهایی‌سازی `README.md` | `sql/project.sql` (بخش تریگرها و `seed data`)، `sql/tests.sql`، `scripts/run.ps1`، `scripts/run.sh`، `README.md` |

### روند ادغام و تحویل نهایی

1. هر عضو روی شاخه (`branch`) جداگانه طبق راهنمای دقیق [docs/git-workflow.md](docs/git-workflow.md) کار کرده و پس از بازبینی (`PR` / `review`) در `main` ادغام کند (`feat/schema-and-views`، `feat/triggers-and-seed`، `test/queries-and-scripts`، `docs/html-guide` و `docs/readme-update`).
2. اجرای صحیح و بدون خطای هر دو فایل `sql/project.sql` و `sql/tests.sql` (حتی در دو اجرای متوالی) با دستور `psql -v ON_ERROR_STOP=1` بررسی شود.
3. برای تحویل نهایی درس، **فقط دو فایل مستقل** `sql/project.sql` و `sql/tests.sql` ارسال شوند.

---

## وضعیت انجام کار

- **مرحله ۱ (تکمیل شده):** ساختار پوشه‌ها، `.gitignore`، فایل `README.md` (فارسی با کلیدواژه‌های فنی انگلیسی) و فایل مستقل `sql/project.sql`.
- **مرحله ۲ (تکمیل شده):** مجموعه تست `sql/tests.sql`، مستندات فارسی `docs/schema.md` و اسکریپت‌های اجرا `scripts/run.ps1` و `scripts/run.sh`.
- **مرحله ۳ (تکمیل شده):** اصلاح `customer.phone` به `VARCHAR(11)`، تغییر نام ویو به `InvoiceSummary` مطابق مستند، ایمن‌سازی قفل ردیف در `fn_payment_validate`، افزودن تست `10.12a/b`، ساخت راهنمای تعاملی `docs/guide.html` و راهنمای گیتهاب `docs/git-workflow.md`.
- **بررسی زنده روی `PostgreSQL 18.7` (تأیید شده):** اجرای **دو بار متوالی** اسکریپت `./scripts/run.sh` (برای اثبات `idempotency`) بدون هیچ خطایی انجام شد؛ تمامی کوئری‌های `Q1`–`Q9`، تست‌های `10.1`–`10.12b`، سناریوهای امتیازی `Bonus 1`–`5b`، ویوهای `InvoiceSummary` و `v_critical_parts` و شمارش نهایی ردیف‌ها (`10/10/10/10/8/7`) با موفقیت `PASS` شدند.
