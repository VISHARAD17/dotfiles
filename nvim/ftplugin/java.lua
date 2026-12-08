-- /ftplugin/java.lua

local JAVA8_HOME = "/Users/visharadborsutkar/Library/Java/JavaVirtualMachines/corretto-1.8.0_472/Contents/Home"
local JAVA21_HOME = "/Users/visharadborsutkar/Library/Java/JavaVirtualMachines/corretto-21.0.9/Contents/Home"

-- Find lombok jar dynamically
local function find_lombok_jar()
  local handle = io.popen("find ~/.gradle/caches/modules-2/files-2.1/org.projectlombok/lombok -name 'lombok-*.jar' 2>/dev/null | head -1")
  if handle then
    local result = handle:read("*a")
    handle:close()
    local jar = result:match("^%s*(.-)%s*$")
    if jar and jar ~= "" and vim.fn.filereadable(jar) == 1 then
      return jar
    end
  end
  return nil
end

local LOMBOK_JAR = find_lombok_jar()

local root_dir = vim.fs.root(0, { "settings.gradle", "settings.gradle.kts", "mvnw", "gradlew" })
  or vim.fs.root(0, { "pom.xml", "build.gradle", "build.gradle.kts" })
if not root_dir then return end

-- Detect Java version from project files
local function detect_java_version(root_dir)
  -- Check build.gradle
  local build_gradle = root_dir .. "/build.gradle"
  if vim.fn.filereadable(build_gradle) == 1 then
    local content = table.concat(vim.fn.readfile(build_gradle), "\n")
    if content:match("VERSION_1_8") or content:match("sourceCompatibility.*1%.8") then
      return 8
    end
  end
  
  -- Check gradle.properties
  local gradle_props = root_dir .. "/gradle.properties"
  if vim.fn.filereadable(gradle_props) == 1 then
    local content = table.concat(vim.fn.readfile(gradle_props), "\n")
    if content:match("sourceCompatibility%s*=%s*1%.8") then
      return 8
    end
  end
  
  -- Check pom.xml
  local pom = root_dir .. "/pom.xml"
  if vim.fn.filereadable(pom) == 1 then
    local content = table.concat(vim.fn.readfile(pom), "\n")
    if content:match("<java%.version>1%.8</java%.version>") or
       content:match("<source>1%.8</source>") then
      return 8
    end
  end
  
  return 21  -- Default to Java 21
end

local java_version = detect_java_version(root_dir)
local project_name = vim.fs.basename(root_dir)
vim.env.JAVA_HOME = java_version == 8 and JAVA8_HOME or JAVA21_HOME

local cmd = { "jdtls", "-data", vim.fn.stdpath("cache") .. "/jdtls/workspaces/" .. project_name }
if LOMBOK_JAR then
  table.insert(cmd, 2, "--jvm-arg=-javaagent:" .. LOMBOK_JAR)
  vim.notify("Using Lombok: " .. vim.fn.fnamemodify(LOMBOK_JAR, ":t"), vim.log.levels.INFO)
else
  vim.notify("Lombok not found - annotation processing may be limited", vim.log.levels.WARN)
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
          java = { home = java_version == 8 and JAVA8_HOME or JAVA21_HOME },
        },
      },
    },
  },
})




--- 
