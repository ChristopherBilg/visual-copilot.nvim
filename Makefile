.PHONY: test
test:
	@nvim --headless --noplugin -u scripts/minimal_init.lua \
		-c "lua MiniTest.run()" -c "qa!"
