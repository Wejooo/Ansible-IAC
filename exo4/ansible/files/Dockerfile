# Image Docker personnalisée construite à partir de Semaphore UI
# On part de l'image officielle et on ajoute nos personnalisations
FROM semaphoreui/semaphore:latest

LABEL maintainer="fiack-tp4"
LABEL version="1.0"
LABEL description="Image Semaphore UI personnalisee pour le TP4 FIACK"

# On inclut un fichier requirements.txt qui sera chargé au démarrage
# (Semaphore installe automatiquement les paquets Python listés dedans)
COPY requirements.txt /etc/semaphore/requirements.txt

# Banner personnalisé pour prouver que l'image est bien la nôtre
COPY welcome.txt /etc/semaphore/welcome.txt
