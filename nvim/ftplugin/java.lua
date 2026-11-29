-- /ftplugin/java.lua

local JAVA8_HOME = "/Library/Internet Plug-Ins/JavaAppletPlugin.plugin/Contents/Home"
local JAVA21_HOME = "/Library/Java/JavaVirtualMachines/amazon-corretto-21.jdk/Contents/Home"

-- Find lombok jar dynamically
local function find_lombok_jar()
  local handle = io.popen("find ~/.gradle/caches/modules-2/files-2.1/org.projectlombok/lombok -name 'lombok-*.jar' 2>/dev/null | head -1")
  if handle then
    local result = handle:read("*a")
    handle:close()
    return result:match("^%s*(.-)%s*$") -- trim whitespace
  end
  return nil
end

local LOMBOK_JAR = find_lombok_jar()

local root_dir = vim.fs.root(0, { "settings.gradle", "settings.gradle.kts", "mvnw", "gradlew" })
  or vim.fs.root(0, { "pom.xml", "build.gradle", "build.gradle.kts" })
if not root_dir then return end

-- Detect Java 8 projects
local java8 = false
local bf = root_dir .. "/build.gradle"
if vim.fn.filereadable(bf) == 1 then
  local content = table.concat(vim.fn.readfile(bf), "\n")
  java8 = content:match("VERSION_1_8") or content:match("sourceCompatibility.*1%.8") or false
end

local project_name = vim.fs.basename(root_dir)
vim.env.JAVA_HOME = JAVA21_HOME

local cmd = { "jdtls", "-data", vim.fn.stdpath("cache") .. "/jdtls/workspaces/" .. project_name }
if LOMBOK_JAR and LOMBOK_JAR ~= "" then
  table.insert(cmd, 2, "--jvm-arg=-javaagent:" .. LOMBOK_JAR)
end

require("jdtls").start_or_attach({
  cmd = cmd,
  root_dir = root_dir,
  settings = {
    java = {
      configuration = {
        runtimes = {
          { name = "JavaSE-1.8", path = JAVA8_HOME },
          { name = "JavaSE-21", path = JAVA21_HOME },
        },
      },
      import = {
        gradle = {
          java = { home = java8 and JAVA8_HOME or JAVA21_HOME },
        },
      },
    },
  },
})




--- 
