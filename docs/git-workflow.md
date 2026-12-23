# راهنمای گیتهاب و تقسیم کامیت‌های تیمی

این سند نقشه گام‌به‌گام پوش کردن پروژه **سیستم پایگاه داده تعمیرگاه خودرو (`Auto_Repair_Shop_Database_System`)** روی GitHub را برای تیم دو نفره (**محمد کریمی** و **معصومه براتی**) مشخص می‌کند تا تاریخچه گیت تمیز، استاندارد (`Conventional Commits`) و بدون تداخل (`Merge Conflict`) باشد.

---

## ۱. جدول خلاصه مسئولیت‌ها، شاخه‌ها و کامیت‌ها

| ترتیب | مسئول | شاخه (`Branch`) | فایل‌ها / بخش | پیام کامیت دقیق |
|---|---|---|---|---|
| ۱ | **محمد کریمی** | `main` | `.gitignore` | `chore: initialize repository structure and gitignore` |
| ۲ | **محمد کریمی** | `feat/schema-and-views` | `sql/project.sql` (بخش‌های ۱، ۲ و ۴: Clean Rebuild، جداول، محدودیت‌ها، ایندکس‌ها و ویوهای `InvoiceSummary` و `v_critical_parts`) | `feat(schema): define core tables, constraints, indexes, and bonus views` |
| ۳ | **محمد کریمی** | `feat/schema-and-views` | `docs/schema.md` | `docs(schema): add ER diagram and data dictionary documentation` |
| ۴ | **معصومه براتی** | `feat/triggers-and-seed` | `sql/project.sql` (بخش ۳: ۵ تریگر امتیازی) | `feat(triggers): implement stock, invoice total, and payment sync triggers` |
| ۵ | **معصومه براتی** | `feat/triggers-and-seed` | `sql/project.sql` (بخش‌های ۵ و ۶: `Seed Data` و بازنشانی `Sequence`ها) | `feat(seed): add specification seed data and identity sequence resets` |
| ۶ | **معصومه براتی** | `test/queries-and-scripts` | `sql/tests.sql` | `test(sql): add required queries Q1-Q10 and bonus trigger test suite` |
| ۷ | **معصومه براتی** | `test/queries-and-scripts` | `scripts/run.sh`، `scripts/run.ps1` | `chore(scripts): add bash and powershell execution runners` |
| ۸ | **محمد کریمی** | `docs/html-guide` | `docs/guide.html` | `docs(guide): add interactive Persian HTML project guide` |
| ۹ | **محمد کریمی** | `docs/html-guide` | `docs/git-workflow.md` | `docs(workflow): add team GitHub branching and commit guide` |
| ۱۰ | **معصومه براتی** | `docs/readme-update` | `README.md` | `docs(readme): finalize setup instructions and team contribution matrix` |

> **نکته درباره فایل `پروژه دوم.pdf`:** اگر می‌خواهید فایل صورت پروژه داخل مخزن GitHub قرار بگیرد، آن را در **گام ۱** همراه `.gitignore` کامیت کنید (`git add .gitignore "پروژه دوم.pdf"`)؛ اگر ترجیح می‌دهید روی GitHub آپلود نشود، خط `*.pdf` را به `.gitignore` اضافه کنید تا به‌صورت محلی باقی بماند.

---

## ۲. مرحله ۰ — راه‌اندازی اولیه مخزن روی GitHub

1. **محمد کریمی** در GitHub یک مخزن جدید به نام `Auto_Repair_Shop_Database_System` بسازد (خالی و بدون `README` یا `.gitignore` پیش‌فرض).
2. از مسیر `Settings → Collaborators → Add people`، اکانت GitHub **معصومه براتی** را دعوت کند و معصومه دعوت را بپذیرد.
3. هر کدام روی سیستم خود نام و ایمیل GitHub خود را تنظیم کنند:

```bash
# روی سیستم محمد کریمی
git config --global user.name "Mohammad Karimi"
git config --global user.email "YOUR_MOHAMMAD_EMAIL@example.com"

# روی سیستم معصومه براتی
git config --global user.name "Masoumeh Barati"
git config --global user.email "YOUR_MASOUMEH_EMAIL@example.com"
```

---

## ۳. دستورات دقیق پوش و کامیت به ترتیب اجرا

### گام ۱ — راه‌اندازی مخزن و `.gitignore` (محمد کریمی)

```bash
git init -b main
git remote add origin https://github.com/<USERNAME>/Auto_Repair_Shop_Database_System.git

git add .gitignore
git commit -m "chore: initialize repository structure and gitignore"
git push -u origin main
```

> پس از این مرحله، **معصومه براتی** مخزن را با `git clone` دریافت می‌کند:
> ```bash
> git clone https://github.com/<USERNAME>/Auto_Repair_Shop_Database_System.git
> cd Auto_Repair_Shop_Database_System
> ```

---

### گام ۲ — طراحی جداول، محدودیت‌ها، ایندکس‌ها، ویوها و مستند `ER` (محمد کریمی)

```bash
git checkout -b feat/schema-and-views

# فقط بخش DDL (بخش‌های 1، 2 و 4) از sql/project.sql را در فایل قرار دهید و کامیت کنید
git add sql/project.sql
git commit -m "feat(schema): define core tables, constraints, indexes, and bonus views"

git add docs/schema.md
git commit -m "docs(schema): add ER diagram and data dictionary documentation"

git push -u origin feat/schema-and-views
```

- **Pull Request:** از `feat/schema-and-views` به `main` باز کنید.
- **معصومه براتی** PR را بررسی (`Review`) و در `main` ادغام (`Merge`) می‌کند.

---

### گام ۳ — پیاده‌سازی تریگرها و درج داده‌های اولیه (معصومه براتی)

> **مهم:** حتماً بعد از Merge شدن گام ۲، ابتدا `main` را آپدیت کنید تا روی فایل مشترک `sql/project.sql` تداخل ایجاد نشود.

```bash
git checkout main
git pull origin main
git checkout -b feat/triggers-and-seed

# کامیت اول: بخش 3 (۵ تریگر امتیازی و توابع آن‌ها) در sql/project.sql
git add sql/project.sql
git commit -m "feat(triggers): implement stock, invoice total, and payment sync triggers"

# کامیت دوم: بخش‌های 5 و 6 (Seed Data دقیق PDF و setval sequenceها) در sql/project.sql
git add sql/project.sql
git commit -m "feat(seed): add specification seed data and identity sequence resets"

git push -u origin feat/triggers-and-seed
```

- **Pull Request:** از `feat/triggers-and-seed` به `main` باز کنید.
- **محمد کریمی** PR را بررسی و در `main` ادغام می‌کند.

---

### گام ۴ — مجموعه تست‌های SQL و اسکریپت‌های اجرا (معصومه براتی)

```bash
git checkout main
git pull origin main
git checkout -b test/queries-and-scripts

git add sql/tests.sql
git commit -m "test(sql): add required queries Q1-Q10 and bonus trigger test suite"

git add scripts/run.sh scripts/run.ps1
git commit -m "chore(scripts): add bash and powershell execution runners"

git push -u origin test/queries-and-scripts
```

- **پیش از PR:** اسکریپت `./scripts/run.sh` (در macOS/Linux) یا `.\scripts\run.ps1` (در Windows) را اجرا کنید تا پاس شدن تمام تست‌ها تأیید شود.
- **Pull Request:** از `test/queries-and-scripts` به `main` باز کنید و پس از بررسی محمد کریمی در `main` ادغام شود.

---

### گام ۵ — صفحه راهنمای تعاملی HTML و مستند گیتهاب (محمد کریمی)

```bash
git checkout main
git pull origin main
git checkout -b docs/html-guide

git add docs/guide.html
git commit -m "docs(guide): add interactive Persian HTML project guide"

git add docs/git-workflow.md
git commit -m "docs(workflow): add team GitHub branching and commit guide"

git push -u origin docs/html-guide
```

- **Pull Request:** از `docs/html-guide` به `main` باز کنید و پس از بررسی معصومه براتی در `main` ادغام شود.

---

### گام ۶ — نهایی‌سازی `README.md` (معصومه براتی)

```bash
git checkout main
git pull origin main
git checkout -b docs/readme-update

git add README.md
git commit -m "docs(readme): finalize setup instructions and team contribution matrix"

git push -u origin docs/readme-update
```

- **Pull Request:** از `docs/readme-update` به `main` باز کنید و در `main` ادغام کنید.

---

## ۴. نکات مهم جلوگیری از `Merge Conflict` و کنترل کیفیت

1. **ترتیب ادغام روی `sql/project.sql`:** چون گام ۲ (محمد کریمی) و گام ۳ (معصومه براتی) هر دو فایل `sql/project.sql` را تغییر می‌دهند، **ابتدا باید PR گام ۲ در `main` ادغام شود** و سپس معصومه با `git pull origin main` شاخه گام ۳ را بسازد.
2. **همگام‌سازی فایل‌های کامل آماده:** اگر پروژه را از قبل به‌صورت کامل در یک پوشه محلی دارید، می‌توانید برای تقسیم دقیق کامیت‌ها در گام ۲ فقط بخش‌های `DDL` و `VIEW` را نگه داشته و کامیت کنید و در گام ۳ بخش‌های تریگر و `Seed Data` را اضافه کنید (یا از یک پوشه پشتیبان/کپی کنار دستتان برای انتقال مرحله‌به‌مرحله استفاده کنید).
3. **بازبینی خودکار با `CodeRabbit` (اختیاری):** پس از ایجاد مخزن گیت و نصب `CodeRabbit CLI`، قبل از هر PR می‌توانید با دستور زیر تغییرات را بررسی کنید:
   ```bash
   coderabbit review --base main
   ```
4. **چک نهایی پیش از تحویل به استاد:**
   ```bash
   git checkout main
   git pull origin main
   ./scripts/run.sh
   ./scripts/run.sh   # اجرای دوم برای اثبات idempotency
   ```
   و در نهایت **فقط دو فایل** `sql/project.sql` و `sql/tests.sql` را در سامانه درس بارگذاری کنید.
