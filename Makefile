.PHONY: install dev test lint format backtest

install:
	pip install -e ".[dev]"
	pre-commit install

dev:
	docker-compose up --build

test:
	pytest tests/ -v --cov=bot --cov=api --cov-report=term-missing

lint:
	flake8 bot/ api/ tests/
	mypy bot/ api/

format:
	black bot/ api/ tests/
	isort bot/ api/ tests/

backtest:
	python -m bot.backtesting.cli $(ARGS)
