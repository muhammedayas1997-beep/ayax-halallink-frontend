document.addEventListener('DOMContentLoaded', () => {
    const submitBtn = document.getElementById('submitBtn');
    const nameInput = document.getElementById('nameInput');
    const responseMessage = document.getElementById('responseMessage');

    // Sauya wannan link din ya zama ainihin URL din backend dinka a Render idan ya tashi
    const API_URL = 'https://ayax-halallink-backend.onrender.com/api'; 

    if (submitBtn) {
        submitBtn.addEventListener('click', async () => {
            const userName = nameInput.value.trim();

            if (!userName) {
                responseMessage.textContent = 'Dan Allah ka rubuta sunanka kafin ka cigaba.';
                responseMessage.style.color = 'red';
                return;
            }

            responseMessage.textContent = 'Ana tura bayanai...';
            responseMessage.style.color = '#0d9488';

            try {
                // Misalin yadda zaka yi Fetch API call zuwa backend dinka
                const response = await fetch(`${API_URL}/test`, {
                    method: 'POST',
                    headers: {
                        'Content-Type': 'application/json'
                    },
                    body: JSON.stringify({ name: userName })
                });

                const data = await response.json();

                if (response.ok) {
                    responseMessage.textContent = `Nasara! ${data.message || 'An karbi bayananka da kyau.'}`;
                    responseMessage.style.color = 'green';
                } else {
                    responseMessage.textContent = `Kuskure: ${data.error || 'An samu matsala wajen haɗawa da backend.'}`;
                    responseMessage.style.color = 'red';
                }
            } catch (error) {
                console.error('Network Error:', error);
                responseMessage.textContent = 'An samu matsala ta network. Tabbatar backend dinka yana aiki a Render.';
                responseMessage.style.color = 'red';
            }
        });
    }
});