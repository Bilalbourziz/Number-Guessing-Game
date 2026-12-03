#!/bin/bash

echo "Enter your username:"
read -r USERNAME

PSQL="psql --username=freecodecamp --dbname=number_guess -t --no-align -c"
USERNAME_SQL=${USERNAME//\'/\'\'}
PLAYER_DATA=$($PSQL "SELECT games_played || ' ' || best_game FROM users WHERE username = '$USERNAME_SQL'")

if [[ -z $PLAYER_DATA ]]
then
  echo "Welcome, $USERNAME! It looks like this is your first time here."
else
  read -r GAMES_PLAYED BEST_GAME <<< "$PLAYER_DATA"
  echo "Welcome back, $USERNAME! You have played $GAMES_PLAYED games, and your best game took $BEST_GAME guesses."
fi

SECRET_NUMBER=$((RANDOM % 1000 + 1))
NUMBER_OF_GUESSES=0

echo "Guess the secret number between 1 and 1000:"
while true
do
  if ! read -r GUESS
  then
    exit 1
  fi
  ((NUMBER_OF_GUESSES++))

  if [[ ! $GUESS =~ ^[+-]?[0-9]+$ ]]
  then
    echo "That is not an integer, guess again:"
  else
    GUESS_SIGN=${GUESS:0:1}
    if [[ $GUESS_SIGN == "-" || $GUESS_SIGN == "+" ]]
    then
      GUESS_DIGITS=${GUESS:1}
    else
      GUESS_SIGN="+"
      GUESS_DIGITS=$GUESS
    fi
    GUESS_DIGITS=${GUESS_DIGITS#"${GUESS_DIGITS%%[!0]*}"}
    [[ -n $GUESS_DIGITS ]] || GUESS_DIGITS=0

    if [[ $GUESS_SIGN == "-" && $GUESS_DIGITS != 0 ]] ||
      (( ${#GUESS_DIGITS} < ${#SECRET_NUMBER} )) ||
      (( ${#GUESS_DIGITS} == ${#SECRET_NUMBER} && 10#$GUESS_DIGITS < SECRET_NUMBER ))
    then
      echo "It's higher than that, guess again:"
    elif (( ${#GUESS_DIGITS} > ${#SECRET_NUMBER} )) ||
      (( ${#GUESS_DIGITS} == ${#SECRET_NUMBER} && 10#$GUESS_DIGITS > SECRET_NUMBER ))
    then
      echo "It's lower than that, guess again:"
    else
      break
    fi
  fi
done

if [[ -z $PLAYER_DATA ]]
then
  $PSQL "INSERT INTO users (username, games_played, best_game) VALUES ('$USERNAME_SQL', 1, $NUMBER_OF_GUESSES)" > /dev/null
else
  $PSQL "UPDATE users SET games_played = games_played + 1, best_game = CASE WHEN best_game = 0 OR best_game > $NUMBER_OF_GUESSES THEN $NUMBER_OF_GUESSES ELSE best_game END WHERE username = '$USERNAME_SQL'" > /dev/null
fi

echo "You guessed it in $NUMBER_OF_GUESSES tries. The secret number was $SECRET_NUMBER. Nice job!"
