#! /bin/bash

# Configuración de la conexión a la base de datos
PSQL="psql --username=freecodecamp --dbname=salon -t --no-align -c"

echo -e "\n~~~~~ MY SALON ~~~~~"

MAIN_MENU() {
  if [[ $1 ]]
  then
    echo -e "\n$1"
  else
    echo -e "\nWelcome to My Salon, how can I help you?"
  fi

  # Mostrar la lista de servicios numerada
  AVAILABLE_SERVICES=$($PSQL "SELECT service_id, name FROM services ORDER BY service_id")
  
  # Si no hay servicios, salir o mostrar un mensaje
  if [[ -z $AVAILABLE_SERVICES ]]
  then
    echo "No services available at this time."
    return
  fi

  # Imprimir la lista de servicios en el formato #) <service>
  echo "$AVAILABLE_SERVICES" | while IFS="|" read SERVICE_ID NAME
  do
    echo "$SERVICE_ID) $NAME"
  done
  
  # Solicitar el ID del servicio
  read SERVICE_ID_SELECTED

  # Verificar si el ID del servicio es un número
  if [[ ! $SERVICE_ID_SELECTED =~ ^[0-9]+$ ]]
  then
    # Si no es un número, volver al menú principal
    MAIN_MENU "That is not a valid service number. Please try again."
    return
  fi

  # Verificar si el servicio existe
  SERVICE_NAME=$($PSQL "SELECT name FROM services WHERE service_id = $SERVICE_ID_SELECTED")

  # Si el servicio no existe
  if [[ -z $SERVICE_NAME ]]
  then
    # Volver al menú principal
    MAIN_MENU "I could not find that service. What would you like today?"
  else
    # Continuar con la reserva de la cita
    APPOINTMENT_MENU $SERVICE_ID_SELECTED $SERVICE_NAME
  fi
}

APPOINTMENT_MENU() {
  # Variables pasadas desde MAIN_MENU
  SERVICE_ID_SELECTED=$1
  SERVICE_NAME=$2

  # 1. Solicitar el número de teléfono
  echo -e "\nWhat's your phone number?"
  read CUSTOMER_PHONE

  # Buscar el cliente existente
  CUSTOMER_ID=$($PSQL "SELECT customer_id FROM customers WHERE phone = '$CUSTOMER_PHONE'")

  # Si el cliente no existe
  if [[ -z $CUSTOMER_ID ]]
  then
    # 2. Solicitar el nombre del nuevo cliente
    echo -e "\nI don't have a record for that phone number, what's your name?"
    read CUSTOMER_NAME

    # Insertar el nuevo cliente
    INSERT_CUSTOMER_RESULT=$($PSQL "INSERT INTO customers(phone, name) VALUES('$CUSTOMER_PHONE', '$CUSTOMER_NAME')")
    
    # Obtener el nuevo customer_id
    CUSTOMER_ID=$($PSQL "SELECT customer_id FROM customers WHERE phone = '$CUSTOMER_PHONE'")

  else
    # Si el cliente ya existe, obtener su nombre
    CUSTOMER_NAME=$($PSQL "SELECT name FROM customers WHERE customer_id = $CUSTOMER_ID")
  fi

  # 3. Solicitar la hora de la cita
  echo -e "\nWhat time would you like your $SERVICE_NAME, $CUSTOMER_NAME?"
  read SERVICE_TIME

  # Insertar la cita
  INSERT_APPOINTMENT_RESULT=$($PSQL "INSERT INTO appointments(customer_id, service_id, time) VALUES($CUSTOMER_ID, $SERVICE_ID_SELECTED, '$SERVICE_TIME')")

  # 4. Mostrar el mensaje de éxito
  if [[ $INSERT_APPOINTMENT_RESULT == "INSERT 0 1" ]]
  then
    echo -e "\nI have put you down for a $SERVICE_NAME at $SERVICE_TIME, $CUSTOMER_NAME."
  fi
}

MAIN_MENU