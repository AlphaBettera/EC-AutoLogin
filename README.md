# EC-AutoLogin
EasyConnect AutoLogin

dsh+glm5.3flash完成，一开始采用ds4.0flash，提出要帮我做一个50m的exe；我希望要做一个简洁的，ds好像也没有很简洁的方法，然后换成glm，一次读取上下文就给出了最优方案。

单文件、约 6KB 纯文本，Windows 10 系统原生支持，无需安装任何软件。 功能：等待 EasyConnect 登录窗口出现 → 等 1.5 秒（让账号密码自动填充）→ 自动点击"登录"按钮一次 → 退出。

快速验证（在新电脑上先做这一步）
打开 EasyConnect，让登录界面显示出来（账号密码已填好）
双击 EC-AutoLogin.bat 前先跑测试模式：
把 bat 文件随便放一个目录，按住 Shift 右键该目录空白处 → "在此处打开 PowerShell 窗口"
输入：.\EC-AutoLogin.bat /test
鼠标会自动移到"登录"按钮上悬停 4 秒。如果鼠标正好停在按钮上，位置就是对的
位置正确后，双击 EC-AutoLogin.bat（或命令行不带参数运行）→ 自动点击登录
开机自动登录（部署到其他电脑）
前提：EasyConnect 已设置开机自启、已记住密码。

把 EC-AutoLogin.bat 拷到目标电脑（放个固定目录，如 C:\Tools\）
双击测试一遍确认能点中按钮
命令行运行：EC-AutoLogin.bat /install
会在当前用户的"启动"文件夹放入一个隐藏启动器（无黑窗口）
之后每次登录 Windows → EasyConnect 启动 → 本工具自动点登录
取消自启：EC-AutoLogin.bat /uninstall
参数微调（用记事本打开 bat，改顶部 CONFIG 区域）
参数	默认值	说明
RelX / RelY	0.7094 / 0.6822	登录按钮在窗口内的相对位置（已按你的截图精确测量）。若按钮没点中，用 /test 配合微调，如 RelY 改 0.70 = 往下移 2%
TimeoutSec	120	等待登录窗口出现的秒数（EasyConnect 启动慢就调大）
AfterWindowMs	1500	窗口出现后再等多久才点击（密码自动填充慢就调大）
ClassPrefix	dlgWindow	窗口类名前缀，改成 '' 可跳过类名检查
工作原理与注意事项
通过进程名 EasyConnect + 窗口类 dlgWindow* + 窗口尺寸范围找到登录窗口，按窗口实际大小乘以相对坐标定位按钮，窗口在哪、多大都能点中
点击用的是真实鼠标事件（点完鼠标回原位），兼容 Qt 自绘界面
如果点击时机太早（密码还没填完），把 AfterWindowMs 调大到 3000
个别杀毒软件可能拦截"启动文件夹里的 vbs"，如被拦截：改用快捷方式方式——右键 bat → 发送到桌面快捷方式 → 把快捷方式放进 Win+R → shell:startup 打开的文件夹（登录时会有几秒黑窗口，属正常）
无需管理员权限；所有写入只涉及当前用户目录
