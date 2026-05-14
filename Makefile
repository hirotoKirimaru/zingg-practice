CONFIG := /zingg/workspace/config/config.json
DC     := docker compose run --rm zingg ./scripts/zingg.sh --conf $(CONFIG) --phase

.PHONY: help pull find label train match trainMatch clean clean-output clean-all

help:
	@echo "Zingg practice targets:"
	@echo "  make pull         - pull the zinggai/zingg docker image"
	@echo "  make find         - phase: findTrainingData (generate candidate pairs to label)"
	@echo "  make label        - phase: label (interactive labeling of pairs)"
	@echo "  make train        - phase: train (train the model on labeled data)"
	@echo "  make match        - phase: match (apply the trained model to all data)"
	@echo "  make trainMatch   - phase: trainMatch (train + match in one shot)"
	@echo "  make clean-output - remove only data/output/"
	@echo "  make clean        - remove data/output/ and models/<modelId>/"
	@echo "  make clean-all    - remove models/ and data/output/ entirely"

pull:
	docker compose pull

find:
	$(DC) findTrainingData

label:
	$(DC) label

train:
	$(DC) train

match:
	$(DC) match

trainMatch:
	$(DC) trainMatch

clean-output:
	rm -rf data/output/*

clean: clean-output
	rm -rf models/customers

clean-all:
	rm -rf models/* data/output/*
