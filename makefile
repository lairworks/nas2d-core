# Source http://make.mad-scientist.net/papers/advanced-auto-dependency-generation/

## Default and top-level targets ##

.DEFAULT_GOAL := nas2d

.PHONY: all
all: nas2d test demoGraphics

# Toolchain: default, gcc, clang, mingw
Toolchain ?= default

# Determine OS (Linux, Darwin, ...)
CURRENT_OS := $(shell uname 2>/dev/null || echo Unknown)
TARGET_OS ?= $(CURRENT_OS)

CURRENT_PLATFORM = $(shell uname -m)
TARGET_PLATFORM ?= $(CURRENT_PLATFORM)

defaultCXX := $(CXX)
defaultWarnFlags := -Wall -Wextra -Wpedantic -Wzero-as-null-pointer-constant -Wnull-dereference -Wold-style-cast -Wcast-qual -Wcast-align -Wdouble-promotion -Wshadow -Wnon-virtual-dtor -Woverloaded-virtual -Wmissing-declarations -Wmissing-include-dirs -Winvalid-pch -Wmissing-format-attribute -Wredundant-decls -Wformat=2
defaultPkgConfig := pkg-config
defaultTARGET_OS := $(TARGET_OS)

gccCXX := g++
gccWarnFlags := $(defaultWarnFlags) -Wduplicated-cond -Wduplicated-branches -Wlogical-op -Wuseless-cast -Weffc++
gccPkgConfig := $(defaultPkgConfig)
gccTARGET_OS := $(defaultTARGET_OS)

clangCXX := clang++
clangWarnNotInterested := -Wno-c++98-compat-pedantic -Wno-pre-c++17-compat
clangWarnAllowed := -Wno-padded
clangWarnKnown := -Wno-unsafe-buffer-usage -Wno-global-constructors -Wno-exit-time-destructors -Wno-unused-member-function
clangWarnShow := -Weverything $(clangWarnNotInterested)
clangWarnFlags := $(clangWarnShow) $(clangWarnAllowed) $(clangWarnKnown)
clangPkgConfig := $(defaultPkgConfig)
clangTARGET_OS := $(defaultTARGET_OS)

mingwCXX := x86_64-w64-mingw32-g++
mingwWarnFlags := $(defaultWarnFlags)
mingwPkgConfig := x86_64-w64-mingw32-pkg-config
mingwTARGET_OS := Windows

CXX := $($(Toolchain)CXX)
WarnFlags := $($(Toolchain)WarnFlags)
PkgConfig := $($(Toolchain)PkgConfig)
TARGET_OS := $($(Toolchain)TARGET_OS)

# Build configuration
CONFIG = Debug

Debug_CXX_FLAGS := -Og -g
Release_CXX_FLAGS := -O3
CONFIG_CXX_FLAGS := $($(CONFIG)_CXX_FLAGS)

# Target specific settings
WindowsSpecialPreprocessorFlags = -DGLEW_STATIC
WindowsExeSuffix := .exe
WindowsRunPrefix := wine
WindowsRunSuffixUnitTest := --gtest_color=yes > >(cat)

#DarwinPkgConfigWithPathFlags = --with-path="$(shell brew --prefix readline)/lib/pkgconfig"
PkgConfigWithPathFlags := $($(TARGET_OS)PkgConfigWithPathFlags)

#DarwinIncludeSearchFlagsExtra = -isystem $(shell brew --prefix)/include

IncludeSearchFlagsExtra := $($(TARGET_OS)IncludeSearchFlagsExtra)
SpecialPreprocessorFlags := -DGLEW_NO_GLU $($(TARGET_OS)SpecialPreprocessorFlags)
SpecialWarnFlags := $($(TARGET_OS)SpecialWarnFlags)
ExeSuffix := $($(TARGET_OS)ExeSuffix)
RunPrefix := $($(TARGET_OS)RunPrefix)
RunSuffixUnitTest := $($(TARGET_OS)RunSuffixUnitTest)

ROOTBUILDDIR := .build
BUILDDIRPREFIX := $(ROOTBUILDDIR)/$(TARGET_OS)/$(TARGET_PLATFORM)/$(Toolchain)/$(CONFIG)/

# Generic expand once on first use variable support
ExpandOnce = $(eval $(1) = $(value 2))$(eval $(1) = $$(eval $(1) := $(value $(1)))$$($(1)))


## NAS2D project ##

SRCDIR := NAS2D
BINDIR := lib
INTDIR := $(BUILDDIRPREFIX)nas2d/intermediate
OUTPUT := $(BUILDDIRPREFIX)nas2d/libnas2d.a
OUTPUT_LINK := $(BINDIR)/libnas2d.a
SRCS := $(shell find $(SRCDIR) -name '*.cpp')
OBJS := $(patsubst $(SRCDIR)/%.cpp,$(INTDIR)/%.o,$(SRCS))

PkgConfigPackages := sdl2 #SDL2_mixer SDL2_image SDL2_ttf glew
$(call ExpandOnce,PkgConfigIncludeSearchFlags,$$(patsubst -I%,-isystem %,$$(shell $$(PkgConfig) $$(PkgConfigWithPathFlags) --cflags-only-I $$(PkgConfigPackages))))
$(call ExpandOnce,PkgConfigLibrarySearchFlags,$$(shell $$(PkgConfig) $$(PkgConfigWithPathFlags) --libs-only-L $$(PkgConfigPackages)))

IncludeSearchFlags = $(PkgConfigIncludeSearchFlags) $(IncludeSearchFlagsExtra)
LibrarySearchFlags = $(PkgConfigLibrarySearchFlags) $(LibrarySearchFlagsExtra)

Linux_OpenGL_LIBS := -lGLEW -lGL
Darwin_OpenGL_LIBS := -lGLEW -framework OpenGL
Windows_OpenGL_LIBS := -lglew32 -lopengl32
OpenGL_LIBS := $($(TARGET_OS)_OpenGL_LIBS)

SDL_LIBS := -lSDL2_image -lSDL2_mixer -lSDL2_ttf -lSDL2

CPPFLAGS = $(IncludeSearchFlags) $(SpecialPreprocessorFlags) $(CPPFLAGS_EXTRA)
CXXFLAGS_WARN := $(WarnFlags) $(SpecialWarnFlags) $(WARN_EXTRA)
CXXFLAGS := $(CXXFLAGS_EXTRA) $(CONFIG_CXX_FLAGS) -std=c++23 $(CXXFLAGS_WARN)
LDFLAGS = $(LibrarySearchFlags) $(LDFLAGS_EXTRA)
LDLIBS := $(LDLIBS_EXTRA) -lstdc++ $(SDL_LIBS) $(OpenGL_LIBS)

PROJECT_FLAGS = $(CPPFLAGS) $(CXXFLAGS)

.PHONY: nas2d
nas2d: $(OUTPUT_LINK)

$(OUTPUT_LINK): $(OUTPUT)
	@mkdir -p "${@D}"
	@ln -sf ../$(OUTPUT) $(OUTPUT_LINK)

$(OUTPUT): $(OBJS)
$(OBJS): $(INTDIR)/%.o : $(SRCDIR)/%.cpp $(INTDIR)/%.dep

-include $(patsubst %.o,%.dep,$(OBJS))


## Unit Test project ##

TESTDIR := test
TESTINTDIR := $(BUILDDIRPREFIX)test/intermediate
TESTOUTPUT := $(BUILDDIRPREFIX)test/test$(ExeSuffix)
TESTSRCS := $(shell find $(TESTDIR) -name '*.cpp')
TESTOBJS := $(patsubst $(TESTDIR)/%.cpp,$(TESTINTDIR)/%.o,$(TESTSRCS))

TESTCPPFLAGS = $(CPPFLAGS) -I./
TESTLDFLAGS = $(LDFLAGS)
TESTLIBS := -lgmock_main -lgmock -lgtest -lpthread $(LDLIBS)

TESTPROJECT_FLAGS = $(TESTCPPFLAGS) $(CXXFLAGS)
TESTPROJECT_LINKFLAGS = $(TESTLDFLAGS) $(TESTLIBS)

.PHONY: test
test: $(TESTOUTPUT)

$(TESTOUTPUT): PROJECT_LINKFLAGS = $(TESTPROJECT_LINKFLAGS)
$(TESTOUTPUT): $(TESTOBJS) $(OUTPUT)

$(TESTOBJS): PROJECT_FLAGS = $(TESTPROJECT_FLAGS)
$(TESTOBJS): $(TESTINTDIR)/%.o : $(TESTDIR)/%.cpp $(TESTINTDIR)/%.dep

-include $(patsubst %.o,%.dep,$(TESTOBJS))


.PHONY: check
check: SHELL := bash
check: | test
	$(RunPrefix) $(TESTOUTPUT) $(GTEST_OPTIONS) $(RunSuffixUnitTest)


## Graphics demo project ##

DEMOGRAPHICSDIR := demoGraphics
DEMOGRAPHICSINTDIR := $(BUILDDIRPREFIX)demoGraphics/intermediate
DEMOGRAPHICSOUTPUT := $(BUILDDIRPREFIX)demoGraphics/demoGraphics$(ExeSuffix)
DEMOGRAPHICSSRCS := $(shell find $(DEMOGRAPHICSDIR) -name '*.cpp')
DEMOGRAPHICSOBJS := $(patsubst $(DEMOGRAPHICSDIR)/%.cpp,$(DEMOGRAPHICSINTDIR)/%.o,$(DEMOGRAPHICSSRCS))

DEMOGRAPHICSPROJECT_FLAGS = $(TESTCPPFLAGS) $(CXXFLAGS)
DEMOGRAPHICSPROJECT_LINKFLAGS = $(TESTLDFLAGS) $(LDLIBS)

.PHONY: demoGraphics
demoGraphics: $(DEMOGRAPHICSOUTPUT)

$(DEMOGRAPHICSOUTPUT): PROJECT_LINKFLAGS = $(DEMOGRAPHICSPROJECT_LINKFLAGS)
$(DEMOGRAPHICSOUTPUT): $(DEMOGRAPHICSOBJS) $(OUTPUT)

$(DEMOGRAPHICSOBJS): PROJECT_FLAGS = $(DEMOGRAPHICSPROJECT_FLAGS)
$(DEMOGRAPHICSOBJS): $(DEMOGRAPHICSINTDIR)/%.o : $(DEMOGRAPHICSDIR)/%.cpp $(DEMOGRAPHICSINTDIR)/%.dep

-include $(patsubst %.o,%.dep,$(DEMOGRAPHICSOBJS))


.PHONY: run-demoGraphics
run-demoGraphics: | demoGraphics
	$(RunPrefix) $(DEMOGRAPHICSOUTPUT)


## Compile rules ##

DEPFLAGS = -MMD -MP
COMPILE.cpp = $(CXX) $(DEPFLAGS) $(PROJECT_FLAGS) $(TARGET_ARCH) -c
POSTCOMPILE = @mv -f $(@:.o=.d) $(@:.o=.dep) && touch $@


%:
	@mkdir -p "${@D}"
	$(CXX) $^ $(PROJECT_LINKFLAGS) -o $@

lib%.a:
	@mkdir -p "${@D}"
	$(AR) rcs $@ $^

%.o:
	@mkdir -p "${@D}"
	$(COMPILE.cpp) $(OUTPUT_OPTION) $<
	$(POSTCOMPILE)

%.dep: ;
.PRECIOUS: %.dep


## Clean ##

.PHONY: clean clean-all
clean:
	-rm --force --recursive $(INTDIR)
clean-all: | clean
	-rm --force --recursive $(ROOTBUILDDIR)
	-rm --force $(OUTPUT_LINK)
	-rm --force --dir $(BINDIR)


## Package ##

PACKAGEDIR := $(ROOTBUILDDIR)/package
VERSION = $(shell git describe --tags --dirty)
PACKAGE_NAME = $(PACKAGEDIR)/nas2d-$(VERSION)-$(TARGET_OS)-$(TARGET_PLATFORM)-$(CONFIG).tar.gz
Darwin_TAR_RENAME_FLAG := -s '!^$(SRCDIR)/!include/\0!'
Linux_TAR_RENAME_FLAG := --transform='s/^$(SRCDIR)/include\/\0/'
TAR_RENAME_FLAG := $($(CURRENT_OS)_TAR_RENAME_FLAG)

.PHONY: package
package: $(OUTPUT) $(shell find $(SRCDIR) -name '*.h')
	@mkdir -p "$(PACKAGEDIR)"
	# Package an "include/" folder containing all header files, plus the library file
	find $(SRCDIR) -name '*.h' | tar -czf $(PACKAGE_NAME) $(TAR_RENAME_FLAG) -T - $(OUTPUT)


## Linting ##

.PHONY: show-warnings
show-warnings:
	@$(MAKE) clean-all > /dev/null
	$(MAKE) --output-sync all CXX=clang++ CXXFLAGS_WARN="$(clangWarnShow)" 2>&1 >/dev/null | grep -o "\[-W.*\]" | sort | uniq
	@$(MAKE) clean-all > /dev/null

.PHONY: lint
lint: cppcheck cppclean cppinclude

CppCheckBuildDir := $(ROOTBUILDDIR)/cppcheck
.PHONY: cppcheck
cppcheck:
	@mkdir -p "$(CppCheckBuildDir)"
	cppcheck --cppcheck-build-dir="$(CppCheckBuildDir)" --quiet "$(SRCDIR)"

.PHONY: cppclean
cppclean:
	cppclean "$(SRCDIR)" --exclude="NAS2D.h" --exclude="Xml"

.PHONY: cppinclude
cppinclude:
	cppinclude --show_details=false --report_limit=30

.PHONY: cppinclude-detailed
cppinclude-detailed:
	cppinclude

.PHONY: format
format:
	clang-format --version
	find NAS2D/ -not -path 'NAS2D/Xml/*' -regex '.*\.\(cpp\|h\)' | xargs clang-format -i


## Debugging ##

.PHONY: stale
stale:
	@$(MAKE) -n | grep -oE '[^ ]+\.cpp$$' || true

.PHONY: stale-objs
stale-objs:
	@$(MAKE) -n | grep -oE '[^ ]+\.o$$' || true


## Compile performance ##

.PHONY: flame-charts
flame-charts:
	$(MAKE) all CXX=clang++ CXXFLAGS_EXTRA="-ftime-trace"


### Linux development package dependencies ###
# This section contains install rules to aid setup and compiling on Linux.
# Only a few common Linux distributions are covered. Other distributions
# should be similar.

RELEASE_FILES = $(wildcard /etc/*-release)
RELEASE_FILE_TAGS = $(filter-out os lsb,$(patsubst /etc/%-release,%,$(RELEASE_FILES)))
RELEASE_SETTING_NAME = $(shell '$(SHELL)' -c '[ -f /etc/os-release ] && . /etc/os-release && echo $${ID}')
LINUX_DISTRIBUTION = $(or $(RELEASE_SETTING_NAME),$(RELEASE_FILE_TAGS),Unknown)
DISTRIBUTION = $(subst Darwin,darwin,$(subst Linux,$(LINUX_DISTRIBUTION),$(CURRENT_OS)))

.PHONY: install-dependencies
install-dependencies:
	@echo
	@echo "Detected distribution: $(DISTRIBUTION)"
	@echo
	$(MAKE) "install-dependencies-$(DISTRIBUTION)"

## Ubuntu ##
.PHONY: install-dependencies-ubuntu
install-dependencies-ubuntu:
	apt --yes install libsdl2-dev libsdl2-mixer-dev libsdl2-image-dev libsdl2-ttf-dev libglew-dev

## Arch Linux ##
.PHONY: install-dependencies-arch
install-dependencies-arch:
	pacman --sync --refresh sdl2 sdl2_mixer sdl2_image sdl2_ttf glew

## MacOS ##
.PHONY: install-dependencies-darwin
install-dependencies-darwin:
	xargs --verbose --no-run-if-empty brew install < BrewDeps.txt || true
	xargs --verbose --no-run-if-empty brew link < BrewDeps.txt


#### Docker related build rules ####

include dockerBuildEnv/makefile

#### CircleCI related build rules ####

.PHONY: circleci-validate circleci-build

circleci-validate:
	circleci config validate
circleci-build:
	circleci build


## GitHub ##
.PHONY: cache-list-all cache-list-main cache-list-current cache-list-stale cache-list-branch cache-delete-main-stale cache-delete-branch
GhMain := origin/main
GhMainSha = $(shell git rev-parse ${GhMain})
GhCacheKeyIncremental := buildCache-
GhCacheLimit := 100
GhCacheFields := id,ref,key,version,sizeInBytes,createdAt,lastAccessedAt
GhCacheListJson := gh cache list --limit $(GhCacheLimit) --json $(GhCacheFields)
GhCacheListMain := $(GhCacheListJson) --ref refs/heads/main --key $(GhCacheKeyIncremental) --jq 'sort_by(.lastAccessedAt)'
GhCacheListBranch := $(GhCacheListJson) --jq '.[] | select(.ref!="refs/heads/main")'
GhCacheDeleteIds := xargs -I '{}' gh cache delete '{}'

cache-list-all:
	$(GhCacheListJson)

cache-list-main:
	$(GhCacheListMain)

cache-list-current:
	$(GhCacheListMain) | jq ".[] | select(.key | endswith(\"${GhMainSha}\"))"

cache-list-stale:
	$(GhCacheListMain) | jq ".[] | select(.key | endswith(\"${GhMainSha}\") | not)"

cache-list-branch:
	$(GhCacheListBranch)

cache-delete-main-stale:
	$(GhCacheListMain) | jq ".[] | select(.key | endswith(\"${GhMainSha}\") | not) | .id" | $(GhCacheDeleteIds)

cache-delete-branch:
	$(GhCacheListBranch) | jq '.id' | $(GhCacheDeleteIds)
