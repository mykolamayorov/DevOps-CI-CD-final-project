from django.http import JsonResponse


def home(request):
    return JsonResponse({
        "application": "DevOps Final Project",
        "status": "running"
    })


def health(request):
    return JsonResponse({"status": "ok"})
