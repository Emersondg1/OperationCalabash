import functions_framework


@functions_framework.http
def commission(request):
    d = request.get_json(silent=True) or {}
    montant = d.get("montant_xof")
    if isinstance(montant, bool) or not isinstance(montant, (int, float)) or montant <= 0:
        return ({"erreur": "montant_xof invalide"}, 400)

    comm = round(montant * 0.02 + (25 if montant < 5000 else 0), 2)
    frais_mm = round(montant * 0.015, 2)
    net = round(montant - comm - frais_mm, 2)

    def clean(val):
        return int(val) if float(val).is_integer() else val

    return {
        "montant_xof": clean(montant),
        "commission": clean(comm),
        "frais_mm": clean(frais_mm),
        "net_commercante": clean(net),
    }
