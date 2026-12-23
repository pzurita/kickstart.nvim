-- ============================================================
-- Build Visual Studio solutions with MSBuild through Overseer.
-- Loaded from PzConfig.lua, after Overseer has been set up.
-- ============================================================

local overseer = require 'overseer'

-- Registers the build task and the build keymaps for a Visual Studio solution located in the current working directory.
-- It's global so that it can be called from the .nvim.lua file of each project.
---@param slnConfig { solutionName: string, solutionPlatforms: string[], solutionDefaultPlatform: string, solutionConfigurations: string[], solutionDefaultConfiguration: string, solutionTargets: string[] }
function RegisterVisualStudioSolution(slnConfig)
  local slnFile = vim.fn.getcwd() .. '/' .. slnConfig.solutionName .. '.sln'

  ---@param slnPath string Path to the .sln file.
  ---@return string? version Version range, or nil on failure.
  ---@return string? err Reason of the failure.
  local function GetVsWhereVersion(slnPath)
    local file, openErr = io.open(slnPath, 'r')
    if not file then return nil, 'Could not open the solution: ' .. openErr end

    local major, commentMajor
    for line in file:lines() do
      -- Anchored to the start of the line so that it doesn't match MinimumVisualStudioVersion.
      major = line:match '^%s*VisualStudioVersion%s*=%s*(%d+)'
      if major then break end
      commentMajor = commentMajor or line:match '^%s*# Visual Studio Version (%d+)'
    end
    file:close()

    -- Fall back to the "# Visual Studio Version 17" comment if there is no VisualStudioVersion line.
    major = major or commentMajor
    if not major then return nil, 'No Visual Studio version found in ' .. slnPath end

    -- Visual Studio major version found in the .sln file -> version range for vswhere.exe.
    local vswhereVersions = {
      ['17'] = '[17.0,18.0)', -- Visual Studio 2022.
      ['18'] = '[18.0,19.0)', -- Visual Studio 2026.
    }

    local version = vswhereVersions[major]
    if not version then return nil, ('Unsupported Visual Studio version %s in %s (only 2022 and 2026 are supported)'):format(major, slnPath) end

    return version
  end

  -- Find MSBuild.exe for Visual Studio 2022 (major version 17) using vswhere
  local function FindMsBuild()
    local msBuildPath
    local vswhere = os.getenv 'ProgramFiles(x86)' .. [[\Microsoft Visual Studio\Installer\vswhere.exe]]
    local version, err = GetVsWhereVersion(slnFile)
    if not version then error(err, 0) end

    local out = vim.fn.systemlist {
      vswhere,
      '-version',
      version,
      '-latest',
      '-requires',
      'Microsoft.Component.MSBuild',
      '-find',
      [[MSBuild\**\Bin\MSBuild.exe]],
    }

    msBuildPath = vim.v.shell_error == 0 and out[1] and vim.trim(out[1]) or ''
    if msBuildPath == '' then error('MSBuild for Visual Studio not found', 0) end
    return msBuildPath
  end

  -- MSVC / MSBuild error format
  local msBuildErrorFormat = table.concat({
    '%f(%l\\,%c): fatal %trror %m',
    '%f(%l\\,%c): %trror %m',
    '%f(%l\\,%c): %tarning %m',
    '%f(%l): fatal %trror %m',
    '%f(%l): %trror %m',
    '%f(%l): %tarning %m',
    '%+G%.%#error LNK%.%#', -- keep linker errors as text-only entries
    '%-G%.%#', -- drop all other output
  }, ',')

  overseer.register_template {
    name = 'Build' .. slnConfig.solutionName,
    desc = 'MSBuild ' .. slnConfig.solutionName .. ' (SN-DBS distributed by default)',
    tags = { overseer.TAG.BUILD },
    params = {
      platform = { type = 'enum', choices = slnConfig.solutionPlatforms, default = slnConfig.solutionDefaultPlatform },
      configuration = { type = 'enum', choices = slnConfig.solutionConfigurations, default = slnConfig.solutionDefaultConfiguration },
      target = { type = 'enum', choices = slnConfig.solutionTargets, default = 'Build' },
      distributed = { type = 'boolean', desc = 'Distribute compilation with SN-DBS', default = true },
    },
    builder = function(params)
      local args = {
        slnFile,
        '-t:' .. params.target,
        '-p:Configuration=' .. params.configuration,
        '-p:Platform=' .. params.platform,
        '-m', -- build projects in parallel
        '-nologo',
        '-v:minimal',
        '-clp:NoSummary', -- don't print every error twice
      }

      -- Build with SN-DBS assuming that the SN-DBS extension for Visual Studio is installed.
      if params.distributed then vim.list_extend(args, {
        '-p:DistributedBuild=true',
        '-p:DistributedBuildId=DBS:nvim' .. os.time(),
      }) end

      return {
        name = string.format('%s %s|%s%s', params.target, params.configuration, params.platform, params.distributed and ' (SN-DBS)' or ''),
        cmd = { FindMsBuild() },
        args = args,
        cwd = vim.fs.dirname(slnFile),
        components = {
          {
            'on_output_quickfix',
            errorformat = msBuildErrorFormat,
            open_on_exit = 'failure', -- open the quickfix window only if the build fails
          },
          'unique', -- a new build replaces the previous build task
          'default',
        },
      }
    end,
  }

  local function run_build(params)
    overseer.run_task({ name = 'Build' .. slnConfig.solutionName, params = params }, function(_, err)
      if err then vim.notify(err, vim.log.levels.ERROR) end
    end)
  end

  -- Ask for one choice and pass it on; pressing Esc cancels the whole sequence
  local function pick(prompt, items, on_choice)
    vim.ui.select(items, { prompt = prompt }, function(choice)
      if choice then on_choice(choice) end
    end)
  end

  -- F7: distributed Release build right away
  vim.keymap.set(
    'n',
    '<F7>',
    function() run_build { configuration = slnConfig.solutionDefaultConfiguration, target = 'Build', distributed = true } end,
    { desc = 'Build Solution (Release, SN-DBS)' }
  )

  -- Shift+F7: choose configuration, target, and SN-DBS on/off
  vim.keymap.set('n', '<S-F7>', function()
    pick('Configuration', slnConfig.solutionConfigurations, function(configuration)
      pick('Target', slnConfig.solutionTargets, function(target)
        pick(
          'Distribute with SN-DBS?',
          { 'Yes', 'No' },
          function(dist) run_build { configuration = configuration, target = target, distributed = dist == 'Yes' } end
        )
      end)
    end)
  end, { desc = 'Build Solution' })
end
