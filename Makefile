# **************************************************************************** #
#                                                                              #
#                                                         :::      ::::::::    #
#    Makefile                                           :+:      :+:    :+:    #
#                                                     +:+ +:+         +:+      #
#    By: hgutterr <marvin@42.fr>                    +#+  +:+       +#+         #
#                                                 +#+#+#+#+#+   +#+            #
#    Created: 2026/12/04 15:04:10 by hgutterr          #+#    #+#              #
#    Updated: 2026/12/04 20:01:23 by hgutterr         ###   ########.fr        #
#                                                                              #
# **************************************************************************** #

NAME = inception

COMPOSE := docker compose \
	-p $(NAME) \
	--env-file srcs/.env \
	-f srcs/docker-compose.yml

DATA_PATH := /home/$(USER)/data

all: up

up:
	mkdir -p $(DATA_PATH)/mariadb
	mkdir -p $(DATA_PATH)/wordpress
	$(COMPOSE) up -d --build

down:
	$(COMPOSE) down

stop:
	$(COMPOSE) stop

start:
	$(COMPOSE) start

build:
	$(COMPOSE) build

logs:
	$(COMPOSE) logs -f

status:
	$(COMPOSE) ps

clean:
	$(COMPOSE) down --rmi local

fclean:
	$(COMPOSE) down --rmi all -v
	sudo rm -rf $(DATA_PATH)/mariadb
	sudo rm -rf $(DATA_PATH)/wordpress

re: fclean
	$(MAKE) all

.PHONY: all up down stop start build \
	logs status clean fclean re