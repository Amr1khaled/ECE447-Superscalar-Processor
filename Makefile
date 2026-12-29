PYTHON ?= python3
.PHONY: test playground
test:
	$(PYTHON) scripts/run.py

playground:
	$(PYTHON) scripts/export.py
